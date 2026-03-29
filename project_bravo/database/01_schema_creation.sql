-- ============================================================================
-- PERSONAL FINANCE TRACKER - DATABASE SCHEMA
-- Oracle SQL Schema with Advanced Integrity & Business Logic Enforcement
-- ============================================================================

-- Drop existing tables (for fresh setup)
BEGIN
   EXECUTE IMMEDIATE 'DROP TABLE expense_logs';
   EXECUTE IMMEDIATE 'DROP TABLE income_logs';
   EXECUTE IMMEDIATE 'DROP TABLE category_budget_limits';
   EXECUTE IMMEDIATE 'DROP TABLE monthly_budgets';
   EXECUTE IMMEDIATE 'DROP TABLE savings_goals';
   EXECUTE IMMEDIATE 'DROP TABLE user_accounts';
   EXECUTE IMMEDIATE 'DROP SEQUENCE user_id_seq';
   EXECUTE IMMEDIATE 'DROP SEQUENCE income_id_seq';
   EXECUTE IMMEDIATE 'DROP SEQUENCE expense_id_seq';
   EXECUTE IMMEDIATE 'DROP SEQUENCE budget_id_seq';
   EXECUTE IMMEDIATE 'DROP SEQUENCE goal_id_seq';
EXCEPTION WHEN OTHERS THEN
   NULL;
END;
/

-- ============================================================================
-- SEQUENCES FOR AUTO-INCREMENT IDs
-- ============================================================================

CREATE SEQUENCE user_id_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE income_id_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE expense_id_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE budget_id_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE goal_id_seq START WITH 1 INCREMENT BY 1;

-- ============================================================================
-- USER ACCOUNTS TABLE
-- ============================================================================

CREATE TABLE user_accounts (
    user_id             NUMBER PRIMARY KEY,
    username            VARCHAR2(50) NOT NULL UNIQUE,
    email               VARCHAR2(100) NOT NULL UNIQUE,
    password_hash       VARCHAR2(255) NOT NULL,
    full_name           VARCHAR2(100) NOT NULL,
    mobile_number       VARCHAR2(15),
    created_date        DATE DEFAULT SYSDATE NOT NULL,
    last_login_date     DATE,
    account_status      VARCHAR2(20) DEFAULT 'ACTIVE' CHECK (account_status IN ('ACTIVE', 'INACTIVE', 'SUSPENDED')),
    currency            VARCHAR2(10) DEFAULT 'USD' NOT NULL,
    monthly_income_goal NUMBER(12,2),
    CONSTRAINT fk_user_accounts CHECK (monthly_income_goal >= 0)
);

-- ============================================================================
-- INCOME LOGS TABLE
-- ============================================================================

CREATE TABLE income_logs (
    income_id           NUMBER PRIMARY KEY,
    user_id             NUMBER NOT NULL REFERENCES user_accounts(user_id) ON DELETE CASCADE,
    income_amount       NUMBER(12,2) NOT NULL,
    income_source       VARCHAR2(100) NOT NULL,
    income_category     VARCHAR2(50) NOT NULL,
    income_date         DATE NOT NULL,
    description         VARCHAR2(500),
    created_date        DATE DEFAULT SYSDATE NOT NULL,
    CONSTRAINT chk_income_amount CHECK (income_amount > 0)
);

-- ============================================================================
-- EXPENSE LOGS TABLE
-- ============================================================================

CREATE TABLE expense_logs (
    expense_id          NUMBER PRIMARY KEY,
    user_id             NUMBER NOT NULL REFERENCES user_accounts(user_id) ON DELETE CASCADE,
    expense_amount      NUMBER(12,2) NOT NULL,
    expense_category    VARCHAR2(50) NOT NULL,
    expense_date        DATE NOT NULL,
    description         VARCHAR2(500),
    payment_method      VARCHAR2(50) NOT NULL,
    created_date        DATE DEFAULT SYSDATE NOT NULL,
    budget_enforced     CHAR(1) DEFAULT 'N' NOT NULL,
    CONSTRAINT chk_expense_amount CHECK (expense_amount > 0),
    CONSTRAINT chk_payment_method CHECK (payment_method IN ('CASH', 'CREDIT_CARD', 'DEBIT_CARD', 'NET_BANKING', 'UPI')),
    CONSTRAINT chk_budget_enforced CHECK (budget_enforced IN ('Y', 'N'))
);

-- ============================================================================
-- MONTHLY BUDGETS TABLE (Overall monthly budget per user)
-- ============================================================================

CREATE TABLE monthly_budgets (
    budget_id           NUMBER PRIMARY KEY,
    user_id             NUMBER NOT NULL REFERENCES user_accounts(user_id) ON DELETE CASCADE,
    budget_month        DATE NOT NULL,
    monthly_limit       NUMBER(12,2) NOT NULL,
    alert_threshold     NUMBER(3) DEFAULT 80 NOT NULL,
    created_date        DATE DEFAULT SYSDATE NOT NULL,
    last_modified_date  DATE,
    CONSTRAINT chk_monthly_limit CHECK (monthly_limit > 0),
    CONSTRAINT chk_alert_threshold CHECK (alert_threshold BETWEEN 1 AND 100),
    CONSTRAINT uq_monthly_budget UNIQUE (user_id, budget_month)
);

-- ============================================================================
-- CATEGORY-SPECIFIC BUDGET LIMITS TABLE
-- ============================================================================

CREATE TABLE category_budget_limits (
    category_limit_id   NUMBER PRIMARY KEY,
    user_id             NUMBER NOT NULL REFERENCES user_accounts(user_id) ON DELETE CASCADE,
    expense_category    VARCHAR2(50) NOT NULL,
    category_limit      NUMBER(12,2) NOT NULL,
    alert_threshold     NUMBER(3) DEFAULT 75 NOT NULL,
    created_date        DATE DEFAULT SYSDATE NOT NULL,
    last_modified_date  DATE,
    CONSTRAINT chk_category_limit CHECK (category_limit > 0),
    CONSTRAINT chk_cat_alert_threshold CHECK (alert_threshold BETWEEN 1 AND 100),
    CONSTRAINT uq_category_limit UNIQUE (user_id, expense_category)
);

-- ============================================================================
-- SAVINGS GOALS TABLE
-- ============================================================================

CREATE TABLE savings_goals (
    goal_id             NUMBER PRIMARY KEY,
    user_id             NUMBER NOT NULL REFERENCES user_accounts(user_id) ON DELETE CASCADE,
    goal_name           VARCHAR2(100) NOT NULL,
    goal_amount         NUMBER(12,2) NOT NULL,
    current_savings     NUMBER(12,2) DEFAULT 0 NOT NULL,
    target_date         DATE NOT NULL,
    goal_status         VARCHAR2(20) DEFAULT 'ACTIVE' CHECK (goal_status IN ('ACTIVE', 'COMPLETED', 'ABANDONED')),
    goal_category       VARCHAR2(50),
    priority            NUMBER(1) CHECK (priority BETWEEN 1 AND 5),
    created_date        DATE DEFAULT SYSDATE NOT NULL,
    last_modified_date  DATE,
    CONSTRAINT chk_goal_amount CHECK (goal_amount > 0),
    CONSTRAINT chk_current_savings CHECK (current_savings >= 0)
);

-- ============================================================================
-- INDEXES FOR PERFORMANCE OPTIMIZATION
-- ============================================================================

CREATE INDEX idx_income_user_date ON income_logs(user_id, income_date DESC);
CREATE INDEX idx_expense_user_date ON expense_logs(user_id, expense_date DESC);
CREATE INDEX idx_expense_category ON expense_logs(user_id, expense_category);
CREATE INDEX idx_budget_user_month ON monthly_budgets(user_id, budget_month DESC);
CREATE INDEX idx_category_limit_user ON category_budget_limits(user_id, expense_category);
CREATE INDEX idx_savings_goal_user ON savings_goals(user_id, goal_status);

-- ============================================================================
-- END OF SCHEMA CREATION
-- ============================================================================

COMMIT;
