'use strict';
require('dotenv').config({ path: require('path').resolve(__dirname, '../../.env') });
const { sequelize } = require('../../src/config/database');
const models = require('../../src/models');
const {
  Role, Permission, RolePermission, Department, User, UserRole,
  Client, Project, Team, TeamMember, Task, Scope, ScopeVersion, Notification,
} = models;
const logger = require('../../src/utils/logger');

// ── Permission matrix ──────────────────────────────────────────────────────
const MODULES = ['projects', 'scopes', 'tasks', 'users', 'clients', 'teams', 'documents', 'reports', 'audit_logs', 'notifications', 'roles', 'departments'];
const ACTIONS = ['create', 'read', 'update', 'delete', 'export', 'import', 'approve'];

const ROLE_PERMISSIONS = {
  super_admin: '*',
  admin: {
    projects: ['create','read','update','delete','export'],
    scopes:   ['create','read','update','delete','approve','export'],
    tasks:    ['create','read','update','delete','export'],
    users:    ['create','read','update','delete'],
    clients:  ['create','read','update','delete'],
    teams:    ['create','read','update','delete'],
    documents:['create','read','update','delete'],
    reports:  ['read','export'],
    audit_logs:['read'],
    notifications:['read'],
    roles:    ['read','create','update'],
    departments:['create','read','update','delete'],
  },
  project_manager: {
    projects: ['create','read','update','export'],
    scopes:   ['create','read','update','approve'],
    tasks:    ['create','read','update','delete'],
    clients:  ['read'],
    teams:    ['read'],
    documents:['create','read','update','delete'],
    reports:  ['read','export'],
    notifications:['read'],
    users:    ['read'],
  },
  scope_analyst: {
    projects: ['read'],
    scopes:   ['create','read','update'],
    tasks:    ['read','update'],
    documents:['create','read'],
    reports:  ['read'],
    notifications:['read'],
  },
  developer: {
    projects: ['read'],
    scopes:   ['read'],
    tasks:    ['read','update'],
    documents:['read'],
    notifications:['read'],
    reports:  ['read'],
  },
  qa_engineer: {
    projects: ['read'],
    scopes:   ['read'],
    tasks:    ['read','update','create'],
    documents:['read','create'],
    notifications:['read'],
    reports:  ['read'],
  },
  client_viewer: {
    projects: ['read'],
    scopes:   ['read'],
    tasks:    ['read'],
    documents:['read'],
    notifications:['read'],
  },
};

const ROLES_META = [
  { name: 'super_admin',     display_name: 'Super Admin',     is_system: true, description: 'Full system access' },
  { name: 'admin',           display_name: 'Administrator',   is_system: true, description: 'Administrative access' },
  { name: 'project_manager', display_name: 'Project Manager', is_system: true, description: 'Manages projects and teams' },
  { name: 'scope_analyst',   display_name: 'Scope Analyst',   is_system: true, description: 'Manages scope documents' },
  { name: 'developer',       display_name: 'Developer',       is_system: true, description: 'Development team member' },
  { name: 'qa_engineer',     display_name: 'QA Engineer',     is_system: true, description: 'Quality assurance' },
  { name: 'client_viewer',   display_name: 'Client Viewer',   is_system: true, description: 'Client portal read-only access' },
];

const DEPARTMENTS_DATA = [
  { name: 'Engineering',        code: 'ENG' },
  { name: 'Product',            code: 'PRD' },
  { name: 'Quality Assurance',  code: 'QA'  },
  { name: 'Business Analysis',  code: 'BA'  },
  { name: 'Management',         code: 'MGT' },
  { name: 'Client Services',    code: 'CS'  },
];

const USERS_DATA = [
  { employee_id: 'EMP001', first_name: 'Super',   last_name: 'Admin',   email: 'superadmin@prohorizon.com', password_hash: 'Admin@1234', role: 'super_admin',     dept: 'Management' },
  { employee_id: 'EMP002', first_name: 'Admin',   last_name: 'User',    email: 'admin@prohorizon.com',      password_hash: 'Admin@1234', role: 'admin',           dept: 'Management' },
  { employee_id: 'EMP003', first_name: 'Rahul',   last_name: 'Sharma',  email: 'pm@prohorizon.com',         password_hash: 'Admin@1234', role: 'project_manager', dept: 'Management' },
  { employee_id: 'EMP004', first_name: 'Priya',   last_name: 'Nair',    email: 'analyst@prohorizon.com',    password_hash: 'Admin@1234', role: 'scope_analyst',   dept: 'Business Analysis' },
  { employee_id: 'EMP005', first_name: 'Arun',    last_name: 'Kumar',   email: 'dev@prohorizon.com',        password_hash: 'Admin@1234', role: 'developer',       dept: 'Engineering' },
  { employee_id: 'EMP006', first_name: 'Sneha',   last_name: 'Pillai',  email: 'qa@prohorizon.com',         password_hash: 'Admin@1234', role: 'qa_engineer',     dept: 'Quality Assurance' },
  { employee_id: 'EMP007', first_name: 'Muthoot', last_name: 'Client',  email: 'client@muthoot.com',        password_hash: 'Admin@1234', role: 'client_viewer',   dept: 'Client Services' },
];

const CLIENTS_DATA = [
  { company_name: 'Muthoot Fincorp Ltd',    client_code: 'CLT-0001', industry: 'NBFC / Chit Fund',      contact_person: 'George Thomas', contact_email: 'george@muthoot.com',           city: 'Kochi',    state: 'Kerala',      portal_enabled: true  },
  { company_name: 'ESAF Small Finance Bank',client_code: 'CLT-0002', industry: 'Banking / Vehicle Loan', contact_person: 'Paul Mathew',   contact_email: 'paul@esaf.com',                city: 'Thrissur', state: 'Kerala',      portal_enabled: true  },
  { company_name: 'ICICI Bank Ltd',         client_code: 'CLT-0003', industry: 'Banking / Used Car LOS', contact_person: 'Anita Rao',     contact_email: 'anita@icici.com',              city: 'Mumbai',   state: 'Maharashtra', portal_enabled: false },
  { company_name: 'Mahindra Finance',       client_code: 'CLT-0004', industry: 'NBFC / Tractor LOS',    contact_person: 'Vikram Mehta',  contact_email: 'vikram@mahindrafinance.com',   city: 'Mumbai',   state: 'Maharashtra', portal_enabled: false },
];

const PROJECTS_DATA = [
  { project_code: 'PRJ-0001', name: 'Muthoot Chit Fund Management System', category: 'Chit Fund',     status: 'active',    priority: 'high',     health: 'green', completion_percentage: 65, start_date: '2025-01-15', end_date: '2025-12-31', budget: 2500000 },
  { project_code: 'PRJ-0002', name: 'ESAF Vehicle Loan LOS',               category: 'Vehicle Loan',  status: 'active',    priority: 'critical', health: 'amber', completion_percentage: 42, start_date: '2025-03-01', end_date: '2025-11-30', budget: 1800000 },
  { project_code: 'PRJ-0003', name: 'ICICI Used Car LOS',                  category: 'Used Car LOS',  status: 'active',    priority: 'high',     health: 'green', completion_percentage: 78, start_date: '2024-10-01', end_date: '2025-09-30', budget: 3200000 },
  { project_code: 'PRJ-0004', name: 'Mahindra Tractor LOS',                category: 'Tractor LOS',   status: 'planning',  priority: 'medium',   health: 'green', completion_percentage:  8, start_date: '2025-06-01', end_date: '2026-03-31', budget: 2100000 },
];

async function seed() {
  try {
    await sequelize.authenticate();
    logger.info('🌱  Starting database seed...');

    await sequelize.sync({ force: true });
    logger.info('✅  Tables created');

    // 1. Permissions
    const permRecords = [];
    for (const mod of MODULES) {
      for (const action of ACTIONS) {
        permRecords.push({ module: mod, action, name: `${mod}:${action}`, description: `${action} on ${mod}` });
      }
    }
    const perms = await Permission.bulkCreate(permRecords, { ignoreDuplicates: true });
    const permMap = {};
    perms.forEach(p => { permMap[p.name] = p.id; });
    logger.info(`✅  ${perms.length} permissions created`);

    // 2. Roles
    const roles = await Role.bulkCreate(ROLES_META, { returning: true });
    const roleMap = {};
    roles.forEach(r => { roleMap[r.name] = r; });
    logger.info(`✅  ${roles.length} roles created`);

    // 3. Role-permission assignments
    const rpRecords = [];
    for (const [roleName, matrix] of Object.entries(ROLE_PERMISSIONS)) {
      const role = roleMap[roleName];
      if (!role) continue;
      let permIds = [];
      if (matrix === '*') {
        permIds = perms.map(p => p.id);
      } else {
        for (const [mod, actions] of Object.entries(matrix)) {
          for (const action of actions) {
            const key = `${mod}:${action}`;
            if (permMap[key]) permIds.push(permMap[key]);
          }
        }
      }
      permIds.forEach(pid => rpRecords.push({ role_id: role.id, permission_id: pid }));
    }
    await RolePermission.bulkCreate(rpRecords, { ignoreDuplicates: true });
    logger.info(`✅  Role-permissions assigned`);

    // 4. Departments
    const depts = await Department.bulkCreate(DEPARTMENTS_DATA, { returning: true });
    const deptMap = {};
    depts.forEach(d => { deptMap[d.name] = d.id; });
    logger.info(`✅  ${depts.length} departments created`);

    // 5. Users
    const createdUsers = [];
    for (const u of USERS_DATA) {
      const user = await User.create({
        employee_id: u.employee_id,
        first_name: u.first_name,
        last_name: u.last_name,
        email: u.email,
        password_hash: u.password_hash,
        department_id: deptMap[u.dept] || null,
        is_active: true,
        is_email_verified: true,
        designation: u.role.replace(/_/g, ' ').replace(/\b\w/g, l => l.toUpperCase()),
      });
      const role = roleMap[u.role];
      if (role) await UserRole.create({ user_id: user.id, role_id: role.id });
      createdUsers.push(user);
      logger.info(`  👤  Created user: ${user.email}`);
    }

    const pmUser     = createdUsers.find(u => u.email === 'pm@prohorizon.com');
    const devUser    = createdUsers.find(u => u.email === 'dev@prohorizon.com');
    const qaUser     = createdUsers.find(u => u.email === 'qa@prohorizon.com');
    const analystUser= createdUsers.find(u => u.email === 'analyst@prohorizon.com');
    const adminUser  = createdUsers.find(u => u.email === 'admin@prohorizon.com');

    // 6. Clients
    const createdClients = await Client.bulkCreate(
      CLIENTS_DATA.map(c => ({ ...c, account_manager_id: pmUser?.id })),
      { returning: true }
    );
    logger.info(`✅  ${createdClients.length} clients created`);

    // 7. Projects
    const createdProjects = [];
    for (let i = 0; i < PROJECTS_DATA.length; i++) {
      const proj = await Project.create({
        ...PROJECTS_DATA[i],
        client_id: createdClients[i].id,
        manager_id: pmUser?.id,
        created_by: pmUser?.id,
      });
      createdProjects.push(proj);
    }
    logger.info(`✅  ${createdProjects.length} projects created`);

    // 8. Teams
    const teamsData = [
      { name: 'Engineering Team',       description: 'Full-stack development team',        team_lead_id: devUser?.id,     department_id: deptMap['Engineering'],       created_by: adminUser?.id },
      { name: 'QA & Testing Team',      description: 'Quality assurance and testing team', team_lead_id: qaUser?.id,      department_id: deptMap['Quality Assurance'], created_by: adminUser?.id },
      { name: 'Business Analysis Team', description: 'Requirements and scope analysis',    team_lead_id: analystUser?.id, department_id: deptMap['Business Analysis'], created_by: adminUser?.id },
    ];
    const createdTeams = await Team.bulkCreate(teamsData, { returning: true });
    logger.info(`✅  ${createdTeams.length} teams created`);

    // 9. Team Members
    const tmRecords = [
      { team_id: createdTeams[0].id, user_id: devUser?.id,     role_in_team: 'lead',   is_active: true, joined_at: new Date('2025-01-15') },
      { team_id: createdTeams[0].id, user_id: pmUser?.id,      role_in_team: 'member', is_active: true, joined_at: new Date('2025-01-15') },
      { team_id: createdTeams[1].id, user_id: qaUser?.id,      role_in_team: 'lead',   is_active: true, joined_at: new Date('2025-01-15') },
      { team_id: createdTeams[1].id, user_id: analystUser?.id, role_in_team: 'member', is_active: true, joined_at: new Date('2025-02-01') },
      { team_id: createdTeams[2].id, user_id: analystUser?.id, role_in_team: 'lead',   is_active: true, joined_at: new Date('2025-01-15') },
      { team_id: createdTeams[2].id, user_id: pmUser?.id,      role_in_team: 'member', is_active: true, joined_at: new Date('2025-01-15') },
    ].filter(tm => tm.user_id != null);
    await TeamMember.bulkCreate(tmRecords, { ignoreDuplicates: true });
    logger.info(`✅  Team members assigned`);

    // 10. Tasks
    const now = new Date();
    const daysAgo  = d => new Date(now.getTime() - d * 86400000);
    const daysAhead = d => new Date(now.getTime() + d * 86400000);

    const tasksData = [
      // PRJ-0001 Muthoot
      { task_code: 'TSK-0001', title: 'Chit Fund Module — Database Design',          project_id: createdProjects[0].id, assignee_id: devUser?.id,     reporter_id: pmUser?.id, status: 'done',        priority: 'high',   task_type: 'feature',  start_date: daysAgo(90),  due_date: daysAgo(60),  estimated_hours: 24, completed_at: daysAgo(62) },
      { task_code: 'TSK-0002', title: 'Member Enrollment API',                       project_id: createdProjects[0].id, assignee_id: devUser?.id,     reporter_id: pmUser?.id, status: 'done',        priority: 'high',   task_type: 'feature',  start_date: daysAgo(60),  due_date: daysAgo(30),  estimated_hours: 32, completed_at: daysAgo(31) },
      { task_code: 'TSK-0003', title: 'Instalment Collection UI',                    project_id: createdProjects[0].id, assignee_id: devUser?.id,     reporter_id: pmUser?.id, status: 'in_progress', priority: 'high',   task_type: 'feature',  start_date: daysAgo(20),  due_date: daysAhead(10), estimated_hours: 40 },
      { task_code: 'TSK-0004', title: 'Chit Auction Workflow Testing',               project_id: createdProjects[0].id, assignee_id: qaUser?.id,      reporter_id: pmUser?.id, status: 'testing',     priority: 'medium', task_type: 'testing',  start_date: daysAgo(10),  due_date: daysAhead(5),  estimated_hours: 16 },

      // PRJ-0002 ESAF
      { task_code: 'TSK-0005', title: 'Loan Origination — Requirements Analysis',   project_id: createdProjects[1].id, assignee_id: analystUser?.id, reporter_id: pmUser?.id, status: 'done',        priority: 'critical', task_type: 'analysis', start_date: daysAgo(80), due_date: daysAgo(50), estimated_hours: 20, completed_at: daysAgo(52) },
      { task_code: 'TSK-0006', title: 'Vehicle Valuation API Integration',          project_id: createdProjects[1].id, assignee_id: devUser?.id,     reporter_id: pmUser?.id, status: 'in_progress', priority: 'critical', task_type: 'feature',  start_date: daysAgo(25), due_date: daysAhead(7),  estimated_hours: 48 },
      { task_code: 'TSK-0007', title: 'KYC Document Verification Module',           project_id: createdProjects[1].id, assignee_id: devUser?.id,     reporter_id: pmUser?.id, status: 'backlog',     priority: 'high',     task_type: 'feature',  start_date: daysAhead(5),due_date: daysAhead(30), estimated_hours: 36 },
      { task_code: 'TSK-0008', title: 'Loan Application Performance Testing',       project_id: createdProjects[1].id, assignee_id: qaUser?.id,      reporter_id: pmUser?.id, status: 'backlog',     priority: 'medium',   task_type: 'testing',  start_date: daysAhead(15),due_date: daysAhead(35), estimated_hours: 24 },

      // PRJ-0003 ICICI
      { task_code: 'TSK-0009', title: 'Used Car LOS — Core Engine',                 project_id: createdProjects[2].id, assignee_id: devUser?.id,     reporter_id: pmUser?.id, status: 'done',        priority: 'high',   task_type: 'feature',  start_date: daysAgo(120), due_date: daysAgo(80),  estimated_hours: 60, completed_at: daysAgo(85) },
      { task_code: 'TSK-0010', title: 'Credit Scoring Integration',                 project_id: createdProjects[2].id, assignee_id: devUser?.id,     reporter_id: pmUser?.id, status: 'done',        priority: 'critical',task_type: 'feature',  start_date: daysAgo(80),  due_date: daysAgo(40),  estimated_hours: 40, completed_at: daysAgo(42) },
      { task_code: 'TSK-0011', title: 'Dealer Portal — UI Completion',              project_id: createdProjects[2].id, assignee_id: devUser?.id,     reporter_id: pmUser?.id, status: 'in_progress', priority: 'high',   task_type: 'feature',  start_date: daysAgo(15),  due_date: daysAhead(5),  estimated_hours: 28 },
      { task_code: 'TSK-0012', title: 'End-to-End Regression Testing',              project_id: createdProjects[2].id, assignee_id: qaUser?.id,      reporter_id: pmUser?.id, status: 'todo',        priority: 'high',   task_type: 'testing',  start_date: daysAhead(5), due_date: daysAhead(20), estimated_hours: 32 },

      // PRJ-0004 Mahindra
      { task_code: 'TSK-0013', title: 'Tractor LOS — Scope Definition',             project_id: createdProjects[3].id, assignee_id: analystUser?.id, reporter_id: pmUser?.id, status: 'done',        priority: 'high',   task_type: 'analysis', start_date: daysAgo(30),  due_date: daysAgo(15),  estimated_hours: 16, completed_at: daysAgo(16) },
      { task_code: 'TSK-0014', title: 'Tractor Loan Application Form — Design',     project_id: createdProjects[3].id, assignee_id: devUser?.id,     reporter_id: pmUser?.id, status: 'in_progress', priority: 'medium', task_type: 'feature',  start_date: daysAgo(5),   due_date: daysAhead(20), estimated_hours: 24 },
      { task_code: 'TSK-0015', title: 'Farm Bureau API Integration Research',       project_id: createdProjects[3].id, assignee_id: analystUser?.id, reporter_id: pmUser?.id, status: 'backlog',     priority: 'low',    task_type: 'research', start_date: daysAhead(10),due_date: daysAhead(40), estimated_hours: 12 },
    ].map(t => ({
      ...t,
      start_date: t.start_date instanceof Date ? t.start_date.toISOString().split('T')[0] : t.start_date,
      due_date:   t.due_date instanceof Date   ? t.due_date.toISOString().split('T')[0]   : t.due_date,
      completed_at: t.completed_at || null,
    }));

    const createdTasks = await Task.bulkCreate(tasksData, { returning: true });
    logger.info(`✅  ${createdTasks.length} tasks created`);

    // 11. Scopes
    const scopesData = [
      // Muthoot
      { title: 'Chit Fund Member Management',      description: 'Complete member lifecycle: enrolment, KYC, nominations, and management.',         project_id: createdProjects[0].id, status: 'approved',       priority: 'high',   scope_type: 'in-scope',     created_by: analystUser?.id, approved_by: pmUser?.id, approved_at: daysAgo(60), current_version: '2.0', completion_percentage: 100 },
      { title: 'Instalment Collection & Receipts', description: 'Online and offline instalment collection with automated receipt generation.',      project_id: createdProjects[0].id, status: 'approved',       priority: 'high',   scope_type: 'in-scope',     created_by: analystUser?.id, approved_by: pmUser?.id, approved_at: daysAgo(45), current_version: '1.1', completion_percentage: 75  },
      { title: 'Chit Auction Management',          description: 'Automated bidding process, prize allocation, and subscriber notifications.',       project_id: createdProjects[0].id, status: 'under_review',   priority: 'medium', scope_type: 'in-scope',     created_by: analystUser?.id, current_version: '1.0', completion_percentage: 30  },
      { title: 'Mobile App Integration',           description: 'Customer-facing mobile app for instalment tracking.',                              project_id: createdProjects[0].id, status: 'draft',          priority: 'low',    scope_type: 'out-of-scope', created_by: analystUser?.id, current_version: '1.0', completion_percentage: 0   },

      // ESAF
      { title: 'Vehicle Loan Origination System',  description: 'End-to-end loan origination from application to disbursement.',                  project_id: createdProjects[1].id, status: 'approved',       priority: 'critical',scope_type: 'in-scope',     created_by: analystUser?.id, approved_by: pmUser?.id, approved_at: daysAgo(40), current_version: '1.2', completion_percentage: 50  },
      { title: 'KYC & Document Verification',      description: 'Aadhaar, PAN, RC Book verification via bureau APIs.',                            project_id: createdProjects[1].id, status: 'under_review',   priority: 'high',   scope_type: 'in-scope',     created_by: analystUser?.id, current_version: '1.0', completion_percentage: 10  },
      { title: 'Credit Score Integration',         description: 'CIBIL and Experian credit score checks during underwriting.',                    project_id: createdProjects[1].id, status: 'change_requested',priority: 'high',  scope_type: 'in-scope',     created_by: analystUser?.id, current_version: '1.1', completion_percentage: 20  },

      // ICICI
      { title: 'Used Car Valuation Engine',        description: 'Integration with vehicle valuation APIs (CAR DEKHO, Spinny) for market pricing.', project_id: createdProjects[2].id, status: 'approved',       priority: 'high',   scope_type: 'in-scope',     created_by: analystUser?.id, approved_by: pmUser?.id, approved_at: daysAgo(90), current_version: '2.1', completion_percentage: 90  },
      { title: 'Dealer Portal & Onboarding',       description: 'Dealer registration, inventory upload, and loan request submission portal.',       project_id: createdProjects[2].id, status: 'approved',       priority: 'high',   scope_type: 'in-scope',     created_by: analystUser?.id, approved_by: pmUser?.id, approved_at: daysAgo(60), current_version: '1.0', completion_percentage: 65  },
    ];

    for (const sc of scopesData) {
      const scope = await Scope.create(sc);
      await ScopeVersion.create({
        scope_id: scope.id,
        version: scope.current_version || '1.0',
        title: scope.title,
        description: scope.description,
        snapshot: scope.toJSON(),
        change_summary: 'Initial version',
        change_type: 'initial',
        created_by: sc.created_by,
      });
    }
    logger.info(`✅  ${scopesData.length} scopes created`);

    // 12. Notifications
    const notifsData = [
      { user_id: pmUser?.id,      title: 'Scope Approved',           body: 'Chit Fund Member Management scope has been approved.', type: 'scope',   is_read: false },
      { user_id: devUser?.id,     title: 'New Task Assigned',        body: 'Dealer Portal UI Completion task is assigned to you.',  type: 'task',    is_read: false },
      { user_id: qaUser?.id,      title: 'Testing Phase Started',    body: 'Chit Auction Workflow is ready for QA testing.',         type: 'task',    is_read: false },
      { user_id: analystUser?.id, title: 'Change Request on Scope',  body: 'Credit Score Integration scope needs revision.',         type: 'scope',   is_read: true  },
      { user_id: pmUser?.id,      title: 'Project Health Alert',     body: 'ESAF Vehicle Loan LOS is showing amber health status.',  type: 'project', is_read: false },
      { user_id: adminUser?.id,   title: 'New User Registered',      body: 'A new team member has been added to the system.',        type: 'user',    is_read: true  },
    ].filter(n => n.user_id != null);

    await Notification.bulkCreate(notifsData);
    logger.info(`✅  ${notifsData.length} notifications created`);

    logger.info('\n🎉  Seed completed successfully!');
    logger.info('\n📋  Login credentials:');
    USERS_DATA.forEach(u => logger.info(`   ${u.email.padEnd(45)} Password: Admin@1234`));

  } catch (err) {
    logger.error(`❌  Seed failed: ${err.message}`, { stack: err.stack });
    process.exit(1);
  } finally {
    await sequelize.close();
  }
}

seed();
