# Personal Finance Tracker - Database Setup Guide

## Overview

This document provides comprehensive instructions for setting up the Oracle SQL database for the Personal Finance Tracker application. The system enforces financial policies at the database level through triggers, constraints, and stored procedures.

---

## Database Architecture

### Schemas & Tables

#### 1. **USER_ACCOUNTS** - Core user information
- **Purpose**: Store user login credentials and preferences
- **Key Features**:
  - Unique username and email validation
  - Account status tracking (ACTIVE, INACTIVE, SUSPENDED)
  - Monthly income goal for tracking
  - Currency preference support

#### 2. **INCOME_LOGS** - Income transaction history
- **Characteristics**: 
  - Multiple income sources supported (SALARY, FREELANCE, INVESTMENT, BONUS, GIFT, BUSINESS, OTHER)
  - Automatic category validation via trigger
  - Date tracking for monthly reporting

#### 3. **EXPENSE_LOGS** - Expense transaction history
- **Characteristics**:
  - Multiple payment methods (CASH, CREDIT_CARD, DEBIT_CARD, NET_BANKING, UPI)
  - Budget enforcement marker for audit trail
  - 10 expense categories enforced
  - Indexed for fast monthly queries

#### 4. **MONTHLY_BUDGETS** - Overall monthly spending limit
- **Purpose**: Set and track monthly expense limits
- **Features**:
  - Alert threshold (1-100%) for warnings
  - Per-user, per-month enforcement
  - Automatic creation with default value when first expense is recorded

#### 5. **CATEGORY_BUDGET_LIMITS** - Category-specific spending limits
- **Purpose**: Fine-grained budget control by expense category
- **Features**:
  - Separate limits for FOOD, TRANSPORT, UTILITIES, etc.
  - Alert thresholds for each category
  - Prevents category overspending

#### 6. **SAVINGS_GOALS** - Long-term savings tracking
- **Purpose**: Track progress toward savings targets
- **Features**:
  - Priority-based goals (1-5)
  - Status tracking (ACTIVE, COMPLETED, ABANDONED)
  - Target date validation
  - Auto-population from surplus income

---

## Database-Level Enforcement (Triggers)

### Budget Enforcement Triggers

#### **TR1: Monthly Budget Limit Enforcement**
- **File**: `02_triggers_enforcement.sql` - `trg_enforce_monthly_budget`
- **Triggered On**: INSERT to EXPENSE_LOGS
- **Logic**:
  - Calculates current month's total expenses
  - Prevents insertion if (current_total + new_expense) > monthly_limit
  - Raises `ORA-20001` error on violation
  - Example: If monthly limit is ₹3,000 and current total is ₹2,900, trying to add ₹200 expense fails

#### **TR2: Category-Specific Budget Enforcement**
- **File**: `02_triggers_enforcement.sql` - `trg_enforce_category_limit`
- **Triggered On**: INSERT to EXPENSE_LOGS
- **Logic**:
  - Checks category-specific limits
  - Prevents insertion if (current_category_total + new_expense) > category_limit
  - Raises `ORA-20002` error on violation

#### **TR3: Savings Goal Auto-Update**
- **File**: `02_triggers_enforcement.sql` - `trg_update_savings_on_income`
- **Triggered On**: INSERT to INCOME_LOGS
- **Logic**:
  - Calculates monthly surplus (income - expenses)
  - Proportionally allocates surplus to active savings goals
  - Prioritizes highest-priority goals first

#### **TR4-5: Category Validation**
- **Files**: `trg_validate_income_category`, `trg_validate_expense_category`
- **Logic**: Ensures only valid categories are used
- **Valid Categories**:
  - **Income**: SALARY, FREELANCE, INVESTMENT, BONUS, GIFT, BUSINESS, OTHER
  - **Expense**: FOOD, TRANSPORT, UTILITIES, ENTERTAINMENT, HEALTHCARE, EDUCATION, SHOPPING, SUBSCRIPTIONS, INSURANCE, OTHER

#### **TR6: Auto-Create Monthly Budget**
- **File**: `02_triggers_enforcement.sql` - `trg_auto_create_monthly_budget`
- **Logic**: Auto-creates default monthly budget (₹150,000 limit) when first expense of month is recorded

---

## Stored Procedures

### Core Operations

#### **sp_add_income**
```sql
sp_add_income(
    p_user_id,           -- User ID
    p_income_amount,     -- Amount (must be > 0)
    p_income_source,     -- Source description
    p_income_category,   -- Category (validated)
    p_income_date,       -- Date (must be <= TODAY)
    p_description,       -- Optional description
    p_status OUT,        -- Return status
    p_message OUT        -- Return message
);
```
- **Validations**: User exists, amount positive, date not in future
- **Actions**: Inserts income, triggers auto-update of savings goals
- **Errors**: Comprehensive error messages with context

#### **sp_add_expense**
```sql
sp_add_expense(
    p_user_id,           -- User ID
    p_expense_amount,    -- Amount (must be > 0)
    p_expense_category,  -- Category (validated)
    p_expense_date,      -- Date (must be <= TODAY)
    p_description,       -- Optional description
    p_payment_method,    -- Payment method (validated)
    p_status OUT,        -- Return status
    p_message OUT,       -- Return message
    p_expense_id OUT     -- Inserted expense ID
);
```
- **Key Feature**: Pre-validates both monthly and category limits before inserting
- **Returns**: Specific error if budget would be exceeded
- **Example Response**:
  ```
  Status: FAILED
  Message: CATEGORY_BUDGET_EXCEEDED: FOOD category limit of ₹500.00 would be exceeded.
           Current total: ₹480.00 + New expense: ₹50.00
  ```

#### **sp_set_monthly_budget**
```sql
sp_set_monthly_budget(
    p_user_id,
    p_budget_month,      -- Date (normalized to month start)
    p_monthly_limit,     -- Limit amount (must be > 0)
    p_alert_threshold,   -- Alert % (1-100, default 80)
    p_status OUT,
    p_message OUT
);
```

#### **sp_set_category_limit**
```sql
sp_set_category_limit(
    p_user_id,
    p_expense_category,
    p_category_limit,    -- Limit for category
    p_alert_threshold,   -- Alert % (1-100, default 75)
    p_status OUT,
    p_message OUT
);
```

#### **sp_create_savings_goal**
```sql
sp_create_savings_goal(
    p_user_id,
    p_goal_name,
    p_goal_amount,
    p_target_date,       -- Must be in future
    p_goal_category,
    p_priority,          -- 1-5 (1=highest)
    p_status OUT,
    p_message OUT,
    p_goal_id OUT
);
```

#### **sp_get_monthly_summary**
```sql
sp_get_monthly_summary(
    p_user_id,
    p_month,
    p_total_income OUT,
    p_total_expenses OUT,
    p_net_balance OUT,
    p_monthly_limit OUT,
    p_budget_remaining OUT,
    p_status OUT
);
```
- **Returns**: Comprehensive monthly financial snapshot

---

## Advanced Queries & Views

### Key Views

#### **v_monthly_category_breakdown**
Shows expense distribution by category for the current month
```
OUTPUT:
- expense_category
- transaction_count
- category_total
- avg_expense
- pct_of_limit (% of category budget used)
```

#### **v_budget_utilization**
Current month budget status for all users
```
OUTPUT:
- monthly_limit
- total_expenses
- budget_remaining
- pct_utilized
- budget_status (ALERT or OK)
```

#### **v_income_expense_trend**
Monthly income vs expense comparison
```
OUTPUT:
- month
- total_income
- total_expenses
- net_savings
```

#### **v_alert_dashboard**
All budget violations across all users
```
Shows:
- Monthly budget violations
- Category limit violations
- Utilization percentages
- Alert severity
```

### Reporting Procedures

#### **sp_get_income_breakdown**
Income sources and patterns analysis

#### **sp_get_budget_alerts**
Categories exceeding or near limits

#### **sp_get_savings_goals_analysis**
Progress tracking with health assessment

#### **fn_get_ytd_summary**
Year-to-date financial summary (returns cursor)

#### **sp_get_budget_variance**
Budgeted vs actual comparison with variance analysis

#### **sp_get_spending_patterns**
Daily spending patterns and anomaly detection

---

## Setup Instructions

### Step 1: Install Oracle Database
- Oracle Database 11g or higher required
- Minimum 500MB free space

### Step 2: Create Database User
```sql
CREATE USER financetracker IDENTIFIED BY secure_password;
GRANT CREATE SESSION TO financetracker;
GRANT CREATE TABLE TO financetracker;
GRANT CREATE PROCEDURE TO financetracker;
GRANT CREATE TRIGGER TO financetracker;
GRANT CREATE SEQUENCE TO financetracker;
GRANT UNLIMITED TABLESPACE TO financetracker;
```

### Step 3: Execute SQL Scripts (In Order)
```sql
-- Connect as financetracker user
CONNECT financetracker/secure_password;

-- Run scripts in this order:
@ 01_schema_creation.sql
@ 02_triggers_enforcement.sql
@ 03_stored_procedures.sql
@ 04_complex_queries.sql
```

### Step 4: Initialize Sample Data (Optional)
```sql
-- Insert sample user
INSERT INTO user_accounts (user_id, username, email, password_hash, full_name, currency)
VALUES (user_id_seq.NEXTVAL, 'john_doe', 'john@example.com', 'hashed_pwd_here', 'John Doe', 'USD');

-- Create monthly budget
EXECUTE sp_set_monthly_budget(1, SYSDATE, 150000, 80);

-- Create category limits
EXECUTE sp_set_category_limit(1, 'FOOD', 500, 75);
EXECUTE sp_set_category_limit(1, 'TRANSPORT', 1000, 75);
```

---

## Error Codes

| Code | Error | Meaning |
|------|-------|---------|
| -20001 | BUDGET_EXCEEDED | Monthly budget limit would be exceeded |
| -20002 | CATEGORY_BUDGET_EXCEEDED | Category-specific limit would be exceeded |
| -20003 | INVALID_CATEGORY | Invalid income category |
| -20004 | INVALID_CATEGORY | Invalid expense category |
| -20005 | GOAL_NOT_COMPLETE | Savings goal amount not reached |

---

## Performance Optimization

### Indexes Created
```
- idx_income_user_date: Optimizes income queries by user and date
- idx_expense_user_date: Optimizes expense queries by user and date
- idx_expense_category: Optimizes category-based filtering
- idx_budget_user_month: Optimizes budget lookups
- idx_category_limit_user: Optimizes category limit lookups
- idx_savings_goal_user: Optimizes savings goal queries
```

### Query Performance Tips
1. Always filter by `user_id` first
2. Use `TRUNC(..., 'MM')` for month-based queries
3. Use parameterized queries to leverage cursor cache

---

## Maintenance

### Monthly Maintenance
```sql
-- Check budget utilization
SELECT * FROM v_budget_utilization WHERE budget_status = 'ALERT';

-- Check for alerts
SELECT * FROM v_alert_dashboard;

-- Analyze spending patterns
EXECUTE sp_get_spending_patterns(user_id, SYSDATE);
```

### Archiving Old Data
```sql
-- Archive expenses older than 2 years
CREATE TABLE expense_logs_archive AS 
SELECT * FROM expense_logs 
WHERE expense_date < ADD_MONTHS(SYSDATE, -24);

DELETE FROM expense_logs 
WHERE expense_date < ADD_MONTHS(SYSDATE, -24);
```

---

## Additional Resources

- PostgreSQL Documentation: https://docs.oracle.com/
- JDBC Connection Pooling: See backend/README.md
- Frontend Integration: See frontend/README.md

---

## Support & Contact

For issues or questions:
1. Check this guide first
2. Review error codes section
3. Examine trigger code in 02_triggers_enforcement.sql
4. Check procedure implementations in 03_stored_procedures.sql
