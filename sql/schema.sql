-- ============================================================================
-- SmartScholar: AI-Enabled Academic Recruitment Platform
-- Database schema (PostgreSQL / Supabase)
-- Rebuilt from the SDP-II project report's ER diagram and data dictionary
-- (Tables 4.1 - 4.5). Original source code was lost; this schema reconstructs
-- the 9-table design described in the report.
-- ============================================================================

create extension if not exists "uuid-ossp";

-- ---------------------------------------------------------------------------
-- user_roles: materializes the role attribute on USER in the ER model.
-- Kept as a physical table because Supabase auth.users cannot be extended
-- with custom columns. Unique constraint enforces "one role per account".
-- ---------------------------------------------------------------------------
create table if not exists user_roles (
    id uuid primary key default uuid_generate_v4(),
    user_id uuid not null unique references auth.users(id) on delete cascade,
    role text not null check (role in ('student', 'supervisor', 'admin')),
    created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- students
-- ---------------------------------------------------------------------------
create table if not exists students (
    id uuid primary key default uuid_generate_v4(),
    user_id uuid not null unique references auth.users(id) on delete cascade,
    full_name text not null,
    email text not null,
    cgpa numeric(3,2) check (cgpa >= 0 and cgpa <= 4),
    research_interest text,                 -- free text, used by TF-IDF
    research_areas text[] default '{}',     -- multi-valued, used by Jaccard
    skills text[] default '{}',             -- multi-valued, used by Jaccard
    degree_sought text check (degree_sought in ('MPhil', 'PhD')),
    university text,
    verified boolean not null default false,
    needs_funding boolean not null default false,
    cv_url text,
    transcript_url text,
    student_id_url text,
    profile_strength int not null default 0 check (profile_strength between 0 and 100),
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- supervisors
-- ---------------------------------------------------------------------------
create table if not exists supervisors (
    id uuid primary key default uuid_generate_v4(),
    user_id uuid not null unique references auth.users(id) on delete cascade,
    full_name text not null,
    department text,
    university text not null,
    domains text[] default '{}',
    required_skills text[] default '{}',
    min_cgpa numeric(3,2) default 0,
    max_students int not null default 1,
    current_students int not null default 0,
    accepting_students boolean not null default true,
    funding_available boolean not null default false,
    available_slots int generated always as (greatest(max_students - current_students, 0)) stored,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- opportunities (research positions posted by a supervisor)
-- ---------------------------------------------------------------------------
create table if not exists opportunities (
    id uuid primary key default uuid_generate_v4(),
    supervisor_id uuid not null references supervisors(id) on delete cascade,
    title text not null,
    description text not null,
    tags text[] default '{}',
    is_open boolean not null default true,
    created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- applications
-- ---------------------------------------------------------------------------
create table if not exists applications (
    id uuid primary key default uuid_generate_v4(),
    student_id uuid not null references students(id) on delete cascade,
    opportunity_id uuid not null references opportunities(id) on delete cascade,
    cover_letter text,
    match_pct numeric(5,2),                 -- match percentage recorded at apply time
    status text not null default 'pending'
        check (status in ('pending', 'shortlisted', 'accepted', 'rejected')),
    created_at timestamptz not null default now(),
    unique (student_id, opportunity_id)      -- prevents duplicate applications
);

-- ---------------------------------------------------------------------------
-- chat_rooms: one conversation per matched (student, supervisor) pair
-- ---------------------------------------------------------------------------
create table if not exists chat_rooms (
    id uuid primary key default uuid_generate_v4(),
    student_id uuid not null references students(id) on delete cascade,
    supervisor_id uuid not null references supervisors(id) on delete cascade,
    last_message text,
    updated_at timestamptz not null default now(),
    unique (student_id, supervisor_id)
);

-- ---------------------------------------------------------------------------
-- chat_messages
-- ---------------------------------------------------------------------------
create table if not exists chat_messages (
    id uuid primary key default uuid_generate_v4(),
    room_id uuid not null references chat_rooms(id) on delete cascade,
    sender_id uuid not null references auth.users(id),
    content text not null,
    created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- notifications
-- ---------------------------------------------------------------------------
create table if not exists notifications (
    id uuid primary key default uuid_generate_v4(),
    user_id uuid not null references auth.users(id) on delete cascade,
    type text not null,                     -- e.g. 'application', 'decision', 'message'
    body text not null,
    is_read boolean not null default false,
    created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- saved_supervisors (student bookmarks)
-- ---------------------------------------------------------------------------
create table if not exists saved_supervisors (
    id uuid primary key default uuid_generate_v4(),
    student_id uuid not null references students(id) on delete cascade,
    supervisor_id uuid not null references supervisors(id) on delete cascade,
    created_at timestamptz not null default now(),
    unique (student_id, supervisor_id)
);

-- ---------------------------------------------------------------------------
-- Indexes
-- ---------------------------------------------------------------------------
create index if not exists idx_opportunities_supervisor on opportunities(supervisor_id);
create index if not exists idx_applications_student on applications(student_id);
create index if not exists idx_applications_opportunity on applications(opportunity_id);
create index if not exists idx_chat_messages_room on chat_messages(room_id);
create index if not exists idx_notifications_user on notifications(user_id, is_read);

-- ---------------------------------------------------------------------------
-- Row Level Security (role-scoped access, matching FR-16: one role per user)
-- ---------------------------------------------------------------------------
alter table students enable row level security;
alter table supervisors enable row level security;
alter table opportunities enable row level security;
alter table applications enable row level security;
alter table chat_rooms enable row level security;
alter table chat_messages enable row level security;
alter table notifications enable row level security;
alter table saved_supervisors enable row level security;
alter table user_roles enable row level security;

create policy "students manage own profile" on students
    for all using (auth.uid() = user_id);

create policy "supervisors manage own profile" on supervisors
    for all using (auth.uid() = user_id);

create policy "anyone authenticated can browse open opportunities" on opportunities
    for select using (is_open = true or supervisor_id in (
        select id from supervisors where user_id = auth.uid()
    ));

create policy "supervisors manage own opportunities" on opportunities
    for insert with check (supervisor_id in (select id from supervisors where user_id = auth.uid()));

create policy "supervisors update own opportunities" on opportunities
    for update using (supervisor_id in (select id from supervisors where user_id = auth.uid()));

create policy "students manage own applications" on applications
    for all using (student_id in (select id from students where user_id = auth.uid()));

create policy "supervisors view applications to their positions" on applications
    for select using (opportunity_id in (
        select o.id from opportunities o
        join supervisors s on s.id = o.supervisor_id
        where s.user_id = auth.uid()
    ));

create policy "supervisors decide on applications" on applications
    for update using (opportunity_id in (
        select o.id from opportunities o
        join supervisors s on s.id = o.supervisor_id
        where s.user_id = auth.uid()
    ));

create policy "participants read their chat rooms" on chat_rooms
    for select using (
        student_id in (select id from students where user_id = auth.uid())
        or supervisor_id in (select id from supervisors where user_id = auth.uid())
    );

create policy "participants read their messages" on chat_messages
    for select using (
        room_id in (
            select id from chat_rooms
            where student_id in (select id from students where user_id = auth.uid())
               or supervisor_id in (select id from supervisors where user_id = auth.uid())
        )
    );

create policy "participants send messages" on chat_messages
    for insert with check (sender_id = auth.uid());

create policy "users read own notifications" on notifications
    for select using (user_id = auth.uid());

create policy "students manage own bookmarks" on saved_supervisors
    for all using (student_id in (select id from students where user_id = auth.uid()));

create policy "users read own role" on user_roles
    for select using (user_id = auth.uid());
