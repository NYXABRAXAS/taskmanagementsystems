-- ============================================================
-- ProHorizon Scope Tracker – Full PostgreSQL Migration
-- Run once on a clean database.
-- ============================================================

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- ── 1. departments ──────────────────────────────────────────
CREATE TABLE IF NOT EXISTS departments (
  id          SERIAL PRIMARY KEY,
  name        VARCHAR(150) NOT NULL UNIQUE,
  code        VARCHAR(50)  UNIQUE,
  description TEXT,
  is_active   BOOLEAN      NOT NULL DEFAULT TRUE,
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ── 2. roles ────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS roles (
  id          SERIAL PRIMARY KEY,
  name        VARCHAR(100) NOT NULL UNIQUE,
  slug        VARCHAR(100) NOT NULL UNIQUE,
  description TEXT,
  is_system   BOOLEAN      NOT NULL DEFAULT FALSE,
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ── 3. permissions ──────────────────────────────────────────
CREATE TABLE IF NOT EXISTS permissions (
  id          SERIAL PRIMARY KEY,
  module      VARCHAR(100) NOT NULL,
  action      VARCHAR(100) NOT NULL,
  description TEXT,
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  UNIQUE (module, action)
);

-- ── 4. role_permissions ──────────────────────────────────────
CREATE TABLE IF NOT EXISTS role_permissions (
  role_id       INTEGER NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
  permission_id INTEGER NOT NULL REFERENCES permissions(id) ON DELETE CASCADE,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (role_id, permission_id)
);

-- ── 5. users ────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS users (
  id                     SERIAL PRIMARY KEY,
  employee_id            VARCHAR(50)  UNIQUE,
  first_name             VARCHAR(100) NOT NULL,
  last_name              VARCHAR(100) NOT NULL,
  email                  VARCHAR(255) NOT NULL UNIQUE,
  password_hash          VARCHAR(255) NOT NULL,
  phone                  VARCHAR(20),
  avatar_url             VARCHAR(500),
  department_id          INTEGER REFERENCES departments(id) ON DELETE SET NULL,
  designation            VARCHAR(150),
  is_active              BOOLEAN     NOT NULL DEFAULT TRUE,
  is_email_verified      BOOLEAN     NOT NULL DEFAULT FALSE,
  last_login_at          TIMESTAMPTZ,
  failed_login_attempts  INTEGER     NOT NULL DEFAULT 0,
  locked_until           TIMESTAMPTZ,
  password_reset_token   VARCHAR(255),
  password_reset_expires TIMESTAMPTZ,
  email_verify_token     VARCHAR(255),
  refresh_token          TEXT,
  preferences            JSONB       NOT NULL DEFAULT '{}',
  created_at             TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at             TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_users_email        ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_department   ON users(department_id);
CREATE INDEX IF NOT EXISTS idx_users_is_active    ON users(is_active);
CREATE INDEX IF NOT EXISTS idx_users_employee_id  ON users(employee_id);

-- ── 6. user_roles ───────────────────────────────────────────
CREATE TABLE IF NOT EXISTS user_roles (
  user_id     INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  role_id     INTEGER NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
  assigned_by INTEGER REFERENCES users(id) ON DELETE SET NULL,
  assigned_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, role_id)
);

-- ── 7. login_history ────────────────────────────────────────
CREATE TABLE IF NOT EXISTS login_history (
  id             SERIAL PRIMARY KEY,
  user_id        INTEGER REFERENCES users(id) ON DELETE SET NULL,  -- nullable: failed logins for unknown emails
  ip_address     VARCHAR(45),
  user_agent     TEXT,
  status         VARCHAR(20) NOT NULL DEFAULT 'success' CHECK (status IN ('success','failed','locked')),
  failure_reason VARCHAR(255),
  location       VARCHAR(255),
  logged_in_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  logged_out_at  TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS idx_login_history_user   ON login_history(user_id);
CREATE INDEX IF NOT EXISTS idx_login_history_status ON login_history(status);

-- ── 8. clients ──────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS clients (
  id                 SERIAL PRIMARY KEY,
  company_name       VARCHAR(255) NOT NULL,
  company_code       VARCHAR(50)  UNIQUE,
  industry           VARCHAR(100),
  website            VARCHAR(255),
  email              VARCHAR(255),
  phone              VARCHAR(20),
  address            TEXT,
  city               VARCHAR(100),
  state              VARCHAR(100),
  country            VARCHAR(100),
  pincode            VARCHAR(20),
  account_manager_id INTEGER REFERENCES users(id) ON DELETE SET NULL,
  is_active          BOOLEAN     NOT NULL DEFAULT TRUE,
  notes              TEXT,
  metadata           JSONB       NOT NULL DEFAULT '{}',
  created_by         INTEGER REFERENCES users(id) ON DELETE SET NULL,
  created_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at         TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_clients_manager ON clients(account_manager_id);
CREATE INDEX IF NOT EXISTS idx_clients_active  ON clients(is_active);

-- ── 9. teams ────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS teams (
  id            SERIAL PRIMARY KEY,
  name          VARCHAR(150) NOT NULL,
  description   TEXT,
  department_id INTEGER REFERENCES departments(id) ON DELETE SET NULL,
  team_lead_id  INTEGER REFERENCES users(id) ON DELETE SET NULL,
  is_active     BOOLEAN     NOT NULL DEFAULT TRUE,
  metadata      JSONB       NOT NULL DEFAULT '{}',
  created_by    INTEGER REFERENCES users(id) ON DELETE SET NULL,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_teams_department ON teams(department_id);
CREATE INDEX IF NOT EXISTS idx_teams_lead       ON teams(team_lead_id);

-- ── 10. team_members ────────────────────────────────────────
CREATE TABLE IF NOT EXISTS team_members (
  id            SERIAL PRIMARY KEY,
  team_id       INTEGER NOT NULL REFERENCES teams(id) ON DELETE CASCADE,
  user_id       INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  role_in_team  VARCHAR(100) NOT NULL DEFAULT 'member',
  joined_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  left_at       TIMESTAMPTZ,
  is_active     BOOLEAN NOT NULL DEFAULT TRUE,
  UNIQUE (team_id, user_id)
);
CREATE INDEX IF NOT EXISTS idx_team_members_team ON team_members(team_id);
CREATE INDEX IF NOT EXISTS idx_team_members_user ON team_members(user_id);

-- ── 11. projects ────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS projects (
  id                    SERIAL PRIMARY KEY,
  project_code          VARCHAR(50) UNIQUE,
  name                  VARCHAR(255) NOT NULL,
  description           TEXT,
  client_id             INTEGER REFERENCES clients(id) ON DELETE SET NULL,
  manager_id            INTEGER REFERENCES users(id) ON DELETE SET NULL,
  category              VARCHAR(100),
  status                VARCHAR(20) NOT NULL DEFAULT 'planning' CHECK (status IN ('planning','active','on_hold','completed','cancelled')),
  priority              VARCHAR(20) NOT NULL DEFAULT 'medium' CHECK (priority IN ('low','medium','high','critical')),
  start_date            DATE,
  end_date              DATE,
  actual_end_date       DATE,
  budget                NUMERIC(15,2),
  budget_spent          NUMERIC(15,2) NOT NULL DEFAULT 0,
  completion_percentage NUMERIC(5,2)  NOT NULL DEFAULT 0,
  health                VARCHAR(10) NOT NULL DEFAULT 'green' CHECK (health IN ('green','amber','red')),
  tags                  TEXT[]      NOT NULL DEFAULT '{}',
  metadata              JSONB       NOT NULL DEFAULT '{}',
  created_by            INTEGER REFERENCES users(id) ON DELETE SET NULL,
  created_at            TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at            TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_projects_status    ON projects(status);
CREATE INDEX IF NOT EXISTS idx_projects_client    ON projects(client_id);
CREATE INDEX IF NOT EXISTS idx_projects_manager   ON projects(manager_id);
CREATE INDEX IF NOT EXISTS idx_projects_health    ON projects(health);

-- ── 12. project_members ─────────────────────────────────────
CREATE TABLE IF NOT EXISTS project_members (
  id          SERIAL PRIMARY KEY,
  project_id  INTEGER NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  user_id     INTEGER NOT NULL REFERENCES users(id)    ON DELETE CASCADE,
  role        VARCHAR(100) NOT NULL DEFAULT 'member',
  is_active   BOOLEAN NOT NULL DEFAULT TRUE,
  joined_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (project_id, user_id)
);
CREATE INDEX IF NOT EXISTS idx_project_members_project ON project_members(project_id);
CREATE INDEX IF NOT EXISTS idx_project_members_user    ON project_members(user_id);

-- ── 13. scopes ──────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS scopes (
  id              SERIAL PRIMARY KEY,
  project_id      INTEGER NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  title           VARCHAR(255) NOT NULL,
  description     TEXT,
  status          VARCHAR(20) NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','pending_approval','approved','rejected','cancelled')),
  current_version VARCHAR(20) NOT NULL DEFAULT '1.0',
  change_type     VARCHAR(20) CHECK (change_type IN ('initial','minor','major')),
  change_reason   TEXT,
  approved_by     INTEGER REFERENCES users(id) ON DELETE SET NULL,
  approved_at     TIMESTAMPTZ,
  metadata        JSONB       NOT NULL DEFAULT '{}',
  created_by      INTEGER REFERENCES users(id) ON DELETE SET NULL,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_scopes_project ON scopes(project_id);
CREATE INDEX IF NOT EXISTS idx_scopes_status  ON scopes(status);

-- ── 14. scope_versions ──────────────────────────────────────
CREATE TABLE IF NOT EXISTS scope_versions (
  id             SERIAL PRIMARY KEY,
  scope_id       INTEGER NOT NULL REFERENCES scopes(id) ON DELETE CASCADE,
  version        VARCHAR(20) NOT NULL,
  title          VARCHAR(255),
  description    TEXT,
  snapshot       JSONB       NOT NULL DEFAULT '{}',
  change_summary TEXT,
  change_type    VARCHAR(20),
  created_by     INTEGER REFERENCES users(id) ON DELETE SET NULL,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (scope_id, version)
);
CREATE INDEX IF NOT EXISTS idx_scope_versions_scope ON scope_versions(scope_id);

-- ── 15. tasks ───────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS tasks (
  id                  SERIAL PRIMARY KEY,
  task_code           VARCHAR(50) UNIQUE,
  project_id          INTEGER NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  scope_id            INTEGER REFERENCES scopes(id) ON DELETE SET NULL,
  parent_task_id      INTEGER REFERENCES tasks(id) ON DELETE SET NULL,
  title               VARCHAR(255) NOT NULL,
  description         TEXT,
  task_type           VARCHAR(50) NOT NULL DEFAULT 'feature' CHECK (task_type IN ('feature','bug','enhancement','documentation','testing','design','devops','research')),
  status              VARCHAR(20) NOT NULL DEFAULT 'backlog' CHECK (status IN ('backlog','todo','in_progress','code_review','testing','done','cancelled')),
  priority            VARCHAR(20) NOT NULL DEFAULT 'medium' CHECK (priority IN ('low','medium','high','critical')),
  assignee_id         INTEGER REFERENCES users(id) ON DELETE SET NULL,
  reporter_id         INTEGER REFERENCES users(id) ON DELETE SET NULL,
  start_date          DATE,
  due_date            DATE,
  completed_at        TIMESTAMPTZ,
  estimated_hours     NUMERIC(10,2),
  logged_hours        NUMERIC(10,2) NOT NULL DEFAULT 0,
  story_points        INTEGER,
  sprint              VARCHAR(100),
  milestone           VARCHAR(255),
  tags                TEXT[]   NOT NULL DEFAULT '{}',
  position            INTEGER  NOT NULL DEFAULT 0,
  is_blocked          BOOLEAN  NOT NULL DEFAULT FALSE,
  blocked_reason      TEXT,
  acceptance_criteria TEXT,
  metadata            JSONB    NOT NULL DEFAULT '{}',
  created_by          INTEGER REFERENCES users(id) ON DELETE SET NULL,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_tasks_project_status ON tasks(project_id, status);
CREATE INDEX IF NOT EXISTS idx_tasks_assignee        ON tasks(assignee_id);
CREATE INDEX IF NOT EXISTS idx_tasks_due_date        ON tasks(due_date);
CREATE INDEX IF NOT EXISTS idx_tasks_scope           ON tasks(scope_id);
CREATE INDEX IF NOT EXISTS idx_tasks_sprint          ON tasks(sprint);

-- ── 16. task_comments ───────────────────────────────────────
CREATE TABLE IF NOT EXISTS task_comments (
  id         SERIAL PRIMARY KEY,
  task_id    INTEGER NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  user_id    INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  content    TEXT NOT NULL,
  is_edited  BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_task_comments_task ON task_comments(task_id);

-- ── 17. task_attachments ────────────────────────────────────
CREATE TABLE IF NOT EXISTS task_attachments (
  id            SERIAL PRIMARY KEY,
  task_id       INTEGER NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  file_name     VARCHAR(255) NOT NULL,
  file_url      VARCHAR(500) NOT NULL,
  file_type     VARCHAR(100),
  file_size     INTEGER,
  uploaded_by   INTEGER REFERENCES users(id) ON DELETE SET NULL,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_task_attachments_task ON task_attachments(task_id);

-- ── 18. task_work_logs ──────────────────────────────────────
CREATE TABLE IF NOT EXISTS task_work_logs (
  id           SERIAL PRIMARY KEY,
  task_id      INTEGER NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  user_id      INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  hours_logged NUMERIC(10,2) NOT NULL,
  work_date    DATE NOT NULL DEFAULT CURRENT_DATE,
  description  TEXT,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_work_logs_task      ON task_work_logs(task_id);
CREATE INDEX IF NOT EXISTS idx_work_logs_user      ON task_work_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_work_logs_work_date ON task_work_logs(work_date);

-- ── 19. documents ───────────────────────────────────────────
CREATE TABLE IF NOT EXISTS documents (
  id           SERIAL PRIMARY KEY,
  project_id   INTEGER REFERENCES projects(id) ON DELETE CASCADE,
  title        VARCHAR(255) NOT NULL,
  description  TEXT,
  file_name    VARCHAR(255) NOT NULL,
  file_url     VARCHAR(500) NOT NULL,
  file_type    VARCHAR(100),
  file_size    INTEGER,
  version      VARCHAR(20) NOT NULL DEFAULT '1.0',
  category     VARCHAR(100),
  tags         TEXT[]  NOT NULL DEFAULT '{}',
  is_public    BOOLEAN NOT NULL DEFAULT FALSE,
  uploaded_by  INTEGER REFERENCES users(id) ON DELETE SET NULL,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_documents_project ON documents(project_id);

-- ── 20. notifications ───────────────────────────────────────
CREATE TABLE IF NOT EXISTS notifications (
  id           SERIAL PRIMARY KEY,
  user_id      INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  type         VARCHAR(100) NOT NULL,
  title        VARCHAR(255) NOT NULL,
  message      TEXT,
  entity_type  VARCHAR(100),
  entity_id    INTEGER,
  is_read      BOOLEAN NOT NULL DEFAULT FALSE,
  read_at      TIMESTAMPTZ,
  metadata     JSONB   NOT NULL DEFAULT '{}',
  created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_notifications_user    ON notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_is_read ON notifications(user_id, is_read);

-- ── 21. audit_logs ──────────────────────────────────────────
CREATE TABLE IF NOT EXISTS audit_logs (
  id            SERIAL PRIMARY KEY,
  user_id       INTEGER REFERENCES users(id) ON DELETE SET NULL,
  action        VARCHAR(100) NOT NULL,
  module        VARCHAR(100) NOT NULL,
  entity_type   VARCHAR(100),
  entity_id     INTEGER,
  entity_name   VARCHAR(255),
  old_values    JSONB,
  new_values    JSONB,
  ip_address    VARCHAR(45),
  user_agent    TEXT,
  request_id    VARCHAR(100),
  status        VARCHAR(20) NOT NULL DEFAULT 'success' CHECK (status IN ('success','failure')),
  error_message TEXT,
  duration_ms   INTEGER,
  metadata      JSONB NOT NULL DEFAULT '{}',
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_audit_user        ON audit_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_audit_module      ON audit_logs(module, action);
CREATE INDEX IF NOT EXISTS idx_audit_entity      ON audit_logs(entity_type, entity_id);
CREATE INDEX IF NOT EXISTS idx_audit_created_at  ON audit_logs(created_at);

-- ============================================================
-- SEED: Roles
-- ============================================================
INSERT INTO roles (name, slug, description, is_system) VALUES
  ('Super Admin',      'super_admin',      'Full system access',                          TRUE),
  ('Admin',            'admin',            'Administrative access',                       TRUE),
  ('Project Manager',  'project_manager',  'Manages projects and teams',                  FALSE),
  ('Team Lead',        'team_lead',        'Leads a team within a project',               FALSE),
  ('Developer',        'developer',        'Works on project tasks',                      FALSE),
  ('Client',           'client',           'External client with read-only access',       FALSE),
  ('Viewer',           'viewer',           'Read-only access to assigned projects',       FALSE)
ON CONFLICT (slug) DO NOTHING;

-- ============================================================
-- SEED: Departments
-- ============================================================
INSERT INTO departments (name, code) VALUES
  ('Engineering',        'ENG'),
  ('Project Management', 'PMO'),
  ('Quality Assurance',  'QA'),
  ('Business Analysis',  'BA'),
  ('Design',             'DESIGN'),
  ('DevOps',             'DEVOPS'),
  ('Finance',            'FIN'),
  ('Human Resources',    'HR')
ON CONFLICT (name) DO NOTHING;

-- ============================================================
-- SEED: Core Permissions
-- ============================================================
INSERT INTO permissions (module, action) VALUES
  ('dashboard',      'read'),
  ('projects',       'read'),
  ('projects',       'create'),
  ('projects',       'update'),
  ('projects',       'delete'),
  ('scopes',         'read'),
  ('scopes',         'create'),
  ('scopes',         'update'),
  ('scopes',         'delete'),
  ('scopes',         'approve'),
  ('tasks',          'read'),
  ('tasks',          'create'),
  ('tasks',          'update'),
  ('tasks',          'delete'),
  ('teams',          'read'),
  ('teams',          'create'),
  ('teams',          'update'),
  ('teams',          'delete'),
  ('users',          'read'),
  ('users',          'create'),
  ('users',          'update'),
  ('users',          'delete'),
  ('clients',        'read'),
  ('clients',        'create'),
  ('clients',        'update'),
  ('clients',        'delete'),
  ('documents',      'read'),
  ('documents',      'create'),
  ('documents',      'update'),
  ('documents',      'delete'),
  ('reports',        'read'),
  ('reports',        'export'),
  ('audit_logs',     'read'),
  ('notifications',  'read'),
  ('settings',       'read'),
  ('settings',       'update')
ON CONFLICT (module, action) DO NOTHING;

-- ============================================================
-- SEED: Super Admin role gets ALL permissions
-- ============================================================
INSERT INTO role_permissions (role_id, permission_id)
  SELECT r.id, p.id FROM roles r, permissions p
  WHERE r.slug = 'super_admin'
ON CONFLICT DO NOTHING;

-- Admin gets everything except audit_logs and settings
INSERT INTO role_permissions (role_id, permission_id)
  SELECT r.id, p.id FROM roles r, permissions p
  WHERE r.slug = 'admin'
    AND p.module NOT IN ('audit_logs')
ON CONFLICT DO NOTHING;

-- Project Manager
INSERT INTO role_permissions (role_id, permission_id)
  SELECT r.id, p.id FROM roles r, permissions p
  WHERE r.slug = 'project_manager'
    AND p.module IN ('dashboard','projects','scopes','tasks','teams','clients','documents','reports','notifications')
ON CONFLICT DO NOTHING;

-- Team Lead
INSERT INTO role_permissions (role_id, permission_id)
  SELECT r.id, p.id FROM roles r, permissions p
  WHERE r.slug = 'team_lead'
    AND p.module IN ('dashboard','projects','scopes','tasks','documents','notifications')
    AND p.action IN ('read','create','update')
ON CONFLICT DO NOTHING;

-- Developer
INSERT INTO role_permissions (role_id, permission_id)
  SELECT r.id, p.id FROM roles r, permissions p
  WHERE r.slug = 'developer'
    AND p.module IN ('dashboard','projects','tasks','documents','notifications')
    AND p.action IN ('read','create','update')
ON CONFLICT DO NOTHING;

-- Client: read-only on projects, scopes, documents
INSERT INTO role_permissions (role_id, permission_id)
  SELECT r.id, p.id FROM roles r, permissions p
  WHERE r.slug = 'client'
    AND p.module IN ('dashboard','projects','scopes','documents','notifications')
    AND p.action = 'read'
ON CONFLICT DO NOTHING;

-- Viewer: read-only everywhere
INSERT INTO role_permissions (role_id, permission_id)
  SELECT r.id, p.id FROM roles r, permissions p
  WHERE r.slug = 'viewer' AND p.action = 'read'
ON CONFLICT DO NOTHING;

-- ============================================================
-- END OF MIGRATION
-- ============================================================
