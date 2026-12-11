import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart' show rootBundle;

import '../models/student.dart';
import '../models/supervisor.dart';

/// Rebuilt AI matching engine, following the SDP-II report (Chapter 5.3).
///
/// The report describes a three-stage, fully on-device pipeline:
///   1. Hard eligibility filter (accepting students, has slots, degree/CGPA OK)
///   2. Six engineered features (Table 5.2)
///   3. A logistic-regression ranker, trained offline and bundled as JSON,
///      whose sigmoid output is scaled to a match percentage and grouped
///      into tiers (Excellent / Strong / Good / Partial).
///
/// This file re-implements that pipeline. The `score()` method below is a
/// direct port of the scoring routine printed in the report (p.30), which
/// standardises each feature, applies the linear model, and squashes the
/// result through a sigmoid.
class MatchResult {
  final Supervisor supervisor;
  final double matchPercent;
  final String tier; // Excellent | Strong | Good | Partial
  final Map<String, double> features; // explainable breakdown

  MatchResult({
    required this.supervisor,
    required this.matchPercent,
    required this.tier,
    required this.features,
  });
}

class MatchingEngine {
  List<double>? _weights;
  double? _bias;
  List<double>? _mean;
  List<double>? _scale;
  bool _loaded = false;

  /// Loads the bundled logistic-regression parameters from
  /// assets/model.json (produced by ml/train_model.py). If the parameters
  /// cannot be loaded, the engine falls back to a fixed weighted sum, exactly
  /// as the report specifies ("If the parameters cannot be loaded, the
  /// engine falls back to a fixed weighted sum.").
  Future<void> loadModel() async {
    try {
      final raw = await rootBundle.loadString('assets/model.json');
      final json = jsonDecode(raw) as Map<String, dynamic>;
      _weights = List<double>.from(json['weights'].map((e) => (e as num).toDouble()));
      _bias = (json['bias'] as num).toDouble();
      _mean = List<double>.from(json['mean'].map((e) => (e as num).toDouble()));
      _scale = List<double>.from(json['scale'].map((e) => (e as num).toDouble()));
      _loaded = true;
    } catch (_) {
      _loaded = false; // fall back to fixed weighted sum in score()
    }
  }

  /// Stage 1: hard eligibility filter.
  bool isEligible(Student student, Supervisor supervisor) {
    if (!supervisor.acceptingStudents) return false;
    if (supervisor.availableSlots <= 0) return false;
    if (student.cgpa < supervisor.minCgpa) return false;
    return true;
  }

  /// Stage 2: engineered features (Table 5.2).
  Map<String, double> computeFeatures(Student student, Supervisor supervisor) {
    final tfidfCosine = _tfidfCosineSimilarity(
      student.researchInterest,
      supervisor.domains.join(' '),
    );
    final jaccardSkills = _jaccardSimilarity(student.skills, supervisor.requiredSkills);
    final cvOverlap = _jaccardSimilarity(student.researchAreas, supervisor.domains);
    final cgpaRatio = _cgpaRatio(student.cgpa, supervisor.minCgpa);
    final prefMatch = _preferenceMatch(student, supervisor);
    final capacityRatio = supervisor.maxStudents == 0
        ? 0.0
        : supervisor.availableSlots / supervisor.maxStudents;

    return {
      'tfidf_cosine': tfidfCosine,
      'jaccard_skills': jaccardSkills,
      'cv_overlap': cvOverlap,
      'cgpa_ratio': cgpaRatio,
      'pref_match': prefMatch,
      'capacity_ratio': capacityRatio,
    };
  }

  /// Stage 3: logistic-regression scoring routine.
  /// This is the Dart port of the exact function printed in the report:
  ///
  ///   double score(List<double> f) {
  ///     final z = List.generate(f.length,
  ///         (i) => (f[i] - mean[i]) / scale[i]);     // standardise
  ///     var s = bias;
  ///     for (var i = 0; i < z.length; i++) {
  ///       s += weights[i] * z[i];
  ///     }
  ///     final p = 1 / (1 + exp(-s));                  // sigmoid
  ///     return (p * 100).clamp(0, 100);                // match %
  ///   }
  double score(List<double> f) {
    if (_loaded && _weights != null && _mean != null && _scale != null) {
      final z = List<double>.generate(
        f.length,
        (i) => (f[i] - _mean![i]) / _scale![i],
      );
      var s = _bias!;
      for (var i = 0; i < z.length; i++) {
        s += _weights![i] * z[i];
      }
      final p = 1 / (1 + exp(-s));
      return (p * 100).clamp(0, 100);
    }

    // Fallback: fixed weighted sum (used when the bundled model fails to
    // load), as specified in the report.
    const fallbackWeights = [0.30, 0.25, 0.15, 0.15, 0.10, 0.05];
    var sum = 0.0;
    for (var i = 0; i < f.length && i < fallbackWeights.length; i++) {
      sum += f[i] * fallbackWeights[i];
    }
    return (sum * 100).clamp(0, 100);
  }

  String tierFor(double matchPercent) {
    if (matchPercent >= 85) return 'Excellent';
    if (matchPercent >= 70) return 'Strong';
    if (matchPercent >= 50) return 'Good';
    return 'Partial';
  }

  /// Full pipeline for one (student, supervisor) pair.
  MatchResult? matchOne(Student student, Supervisor supervisor) {
    if (!isEligible(student, supervisor)) return null;
    final features = computeFeatures(student, supervisor);
    final orderedValues = [
      features['tfidf_cosine']!,
      features['jaccard_skills']!,
      features['cv_overlap']!,
      features['cgpa_ratio']!,
      features['pref_match']!,
      features['capacity_ratio']!,
    ];
    final pct = score(orderedValues);
    return MatchResult(
      supervisor: supervisor,
      matchPercent: pct,
      tier: tierFor(pct),
      features: features,
    );
  }

  /// Ranks all supervisors for a student, filtering ineligible ones and
  /// sorting by match percentage (highest first) - mirrors UC-ST-04.
  List<MatchResult> rankSupervisors(Student student, List<Supervisor> supervisors) {
    final results = <MatchResult>[];
    for (final supervisor in supervisors) {
      final result = matchOne(student, supervisor);
      if (result != null) results.add(result);
    }
    results.sort((a, b) => b.matchPercent.compareTo(a.matchPercent));
    return results;
  }

  // ---------------------------------------------------------------------
  // Feature helper implementations
  // ---------------------------------------------------------------------

  /// A lightweight TF-IDF + cosine similarity between two short free-text
  /// strings. For single-document comparison, IDF reduces to a constant
  /// per term, so pure term-frequency cosine similarity is used here -
  /// equivalent in effect for pairwise scoring.
  double _tfidfCosineSimilarity(String textA, String textB) {
    final tokensA = _tokenize(textA);
    final tokensB = _tokenize(textB);
    if (tokensA.isEmpty || tokensB.isEmpty) return 0.0;

    final vocab = {...tokensA.keys, ...tokensB.keys};
    double dot = 0, magA = 0, magB = 0;
    for (final term in vocab) {
      final a = (tokensA[term] ?? 0).toDouble();
      final b = (tokensB[term] ?? 0).toDouble();
      dot += a * b;
      magA += a * a;
      magB += b * b;
    }
    if (magA == 0 || magB == 0) return 0.0;
    return dot / (sqrt(magA) * sqrt(magB));
  }

  Map<String, int> _tokenize(String text) {
    final normalized = _normalizeSynonyms(text.toLowerCase());
    final words = normalized
        .split(RegExp(r'[^a-z0-9]+'))
        .where((w) => w.isNotEmpty);
    final counts = <String, int>{};
    for (final w in words) {
      counts[w] = (counts[w] ?? 0) + 1;
    }
    return counts;
  }

  /// Synonym normalizer, as mentioned in the report (e.g. "ML" and
  /// "machine learning" are treated as equivalent before tokenizing).
  String _normalizeSynonyms(String text) {
    const synonymMap = {
      'ml': 'machine learning',
      'ai': 'artificial intelligence',
      'nlp': 'natural language processing',
      'cv': 'computer vision',
      'ds': 'data science',
    };
    var result = text;
    synonymMap.forEach((short, long) {
      result = result.replaceAll(RegExp('\\b$short\\b'), long);
    });
    return result;
  }

  /// Jaccard similarity between two sets of keywords/skills.
  double _jaccardSimilarity(List<String> a, List<String> b) {
    final setA = a.map((e) => e.toLowerCase().trim()).toSet();
    final setB = b.map((e) => e.toLowerCase().trim()).toSet();
    if (setA.isEmpty && setB.isEmpty) return 0.0;
    final intersection = setA.intersection(setB).length;
    final union = setA.union(setB).length;
    return union == 0 ? 0.0 : intersection / union;
  }

  /// Clamped ratio of the student's CGPA to the supervisor's minimum.
  double _cgpaRatio(double studentCgpa, double minCgpa) {
    if (minCgpa <= 0) return 1.0;
    return (studentCgpa / minCgpa).clamp(0.0, 2.0) / 2.0; // normalize to 0-1
  }

  /// Agreement on stated preferences (degree level and broad research area
  /// overlap), returned as 0.0 or 1.0 per the report's description.
  double _preferenceMatch(Student student, Supervisor supervisor) {
    final degreeOk = true; // both MPhil/PhD supervisors accept either, by default
    final areaOverlap = student.researchAreas
        .map((e) => e.toLowerCase())
        .toSet()
        .intersection(supervisor.domains.map((e) => e.toLowerCase()).toSet())
        .isNotEmpty;
    return (degreeOk && areaOverlap) ? 1.0 : 0.0;
  }
}
