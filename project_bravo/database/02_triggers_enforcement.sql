-- ============================================================================
-- PERSONAL FINANCE TRACKER - PL/SQL TRIGGERS
-- Database-Level Budget Enforcement and Policy Validation
-- ============================================================================

-- ============================================================================
-- TRIGGER 1: Monthly Budget Limit Enforcement
-- Purpose: Prevent or warn when monthly expenses exceed the monthly budget limit
-- ============================================================================

CREATE OR REPLACE TRIGGER trg_enforce_monthly_budget
BEFORE INSERT ON expense_logs
FOR EACH ROW
DECLARE
    v_monthly_limit        NUMBER(12,2);
    v_current_month_total  NUMBER(12,2);
    v_budget_exists        NUMBER;
    v_current_date         DATE := TRUNC(SYSDATE);
    v_month_start          DATE := TRUNC(v_current_date, 'MM');
    v_month_end            DATE := LAST_DAY(v_current_date);
BEGIN
    -- Get the monthly budget for this user
    BEGIN
        SELECT monthly_limit INTO v_monthly_limit
        FROM monthly_budgets
        WHERE user_id = :NEW.user_id 
        AND TRUNC(budget_month, 'MM') = v_month_start;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            v_budget_exists := 0;
            v_monthly_limit := 999999999; -- No limit if no budget defined
            RETURN; -- Allow expenses if no budget is set
    END;
    
    -- Calculate current month's total expenses (excluding this new one)
    SELECT NVL(SUM(expense_amount), 0) INTO v_current_month_total
    FROM expense_logs
    WHERE user_id = :NEW.user_id
    AND TRUNC(expense_date, 'MM') = v_month_start;
    
    -- Check if adding this expense will exceed the monthly limit
    IF (v_current_month_total + :NEW.expense_amount) > v_monthly_limit THEN
        -- Raise an error to prevent the expense from being recorded
        RAISE_APPLICATION_ERROR(-20001, 
            'BUDGET_EXCEEDED: Monthly budget limit of ₹' || TO_CHAR(v_monthly_limit, '9999.99') || 
            ' would be exceeded. Current total: ₹' || TO_CHAR(v_current_month_total, '9999.99') || 
            ' + New expense: ₹' || TO_CHAR(:NEW.expense_amount, '9999.99'));
    END IF;
    
    -- Mark if budget was enforced for this transaction
    :NEW.budget_enforced := 'Y';
    
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE = -20001 THEN
            RAISE;
        ELSE
            RAISE_APPLICATION_ERROR(-20099, 'Unexpected error in budget trigger: ' || SQLERRM);
        END IF;
END;
/

-- ============================================================================
-- TRIGGER 2: Category-Specific Budget Limit Enforcement
-- Purpose: Prevent or warn when category-specific expenses exceed the limit
-- ============================================================================

CREATE OR REPLACE TRIGGER trg_enforce_category_limit
BEFORE INSERT ON expense_logs
FOR EACH ROW
DECLARE
    v_category_limit       NUMBER(12,2);
    v_current_cat_total    NUMBER(12,2);
    v_limit_exists         NUMBER;
    v_current_month        DATE := TRUNC(SYSDATE, 'MM');
BEGIN
    -- Get the category limit for this user and expense category
    BEGIN
        SELECT category_limit INTO v_category_limit
        FROM category_budget_limits
        WHERE user_id = :NEW.user_id 
        AND expense_category = :NEW.expense_category;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            v_limit_exists := 0;
            RETURN; -- No category limit defined, allow the expense
    END;
    
    -- Calculate current month's total for this category
    SELECT NVL(SUM(expense_amount), 0) INTO v_current_cat_total
    FROM expense_logs
    WHERE user_id = :NEW.user_id
    AND expense_category = :NEW.expense_category
    AND TRUNC(expense_date, 'MM') = v_current_month;
    
    -- Check if adding this expense will exceed the category limit
    IF (v_current_cat_total + :NEW.expense_amount) > v_category_limit THEN
        RAISE_APPLICATION_ERROR(-20002, 
            'CATEGORY_BUDGET_EXCEEDED: ' || :NEW.expense_category || 
            ' category limit of ₹' || TO_CHAR(v_category_limit, '9999.99') || 
            ' would be exceeded. Current total: ₹' || TO_CHAR(v_current_cat_total, '9999.99') || 
            ' + New expense: ₹' || TO_CHAR(:NEW.expense_amount, '9999.99'));
    END IF;
    
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE IN (-20001, -20002) THEN
            RAISE;
        ELSE
            RAISE_APPLICATION_ERROR(-20099, 'Error in category limit trigger: ' || SQLERRM);
        END IF;
END;
/

-- ============================================================================
-- TRIGGER 3: Savings Goal Progress Update
-- Purpose: Auto-update savings goals when income is recorded
-- ============================================================================

CREATE OR REPLACE TRIGGER trg_update_savings_on_income
AFTER INSERT ON income_logs
FOR EACH ROW
DECLARE
    v_surplus_amount    NUMBER(12,2);
    v_total_expenses    NUMBER(12,2);
    v_monthly_income    NUMBER(12,2);
    v_month_start       DATE := TRUNC(:NEW.income_date, 'MM');
BEGIN
    -- Calculate monthly income for this user
    SELECT NVL(SUM(income_amount), 0) INTO v_monthly_income
    FROM income_logs
    WHERE user_id = :NEW.user_id
    AND TRUNC(income_date, 'MM') = v_month_start;
    
    -- Calculate monthly expenses for this user
    SELECT NVL(SUM(expense_amount), 0) INTO v_total_expenses
    FROM expense_logs
    WHERE user_id = :NEW.user_id
    AND TRUNC(expense_date, 'MM') = v_month_start;
    
    -- Calculate surplus
    v_surplus_amount := v_monthly_income - v_total_expenses;
    
    -- Update savings goals with proportional surplus
    IF v_surplus_amount > 0 THEN
        UPDATE savings_goals
        SET current_savings = current_savings + (v_surplus_amount / 10),
            last_modified_date = SYSDATE
        WHERE user_id = :NEW.user_id
        AND goal_status = 'ACTIVE'
        AND ROWNUM <= 1; -- Update highest priority goal first
    END IF;
    
END;
/

-- ============================================================================
-- TRIGGER 4: Prevent Invalid Income Categories
-- Purpose: System maintains valid income categories
-- ============================================================================

CREATE OR REPLACE TRIGGER trg_validate_income_category
BEFORE INSERT ON income_logs
FOR EACH ROW
DECLARE
    v_valid_categories BOOLEAN;
BEGIN
    v_valid_categories := :NEW.income_category IN (
        'SALARY', 'FREELANCE', 'INVESTMENT', 'BONUS', 'GIFT', 'BUSINESS', 'OTHER'
    );
    
    IF NOT v_valid_categories THEN
        RAISE_APPLICATION_ERROR(-20003, 
            'INVALID_CATEGORY: ' || :NEW.income_category || 
            ' is not a valid income category. Valid categories: SALARY, FREELANCE, INVESTMENT, BONUS, GIFT, BUSINESS, OTHER');
    END IF;
END;
/

-- ============================================================================
-- TRIGGER 5: Prevent Invalid Expense Categories
-- Purpose: System maintains valid expense categories
-- ============================================================================

CREATE OR REPLACE TRIGGER trg_validate_expense_category
BEFORE INSERT ON expense_logs
FOR EACH ROW
DECLARE
    v_valid_categories BOOLEAN;
BEGIN
    v_valid_categories := :NEW.expense_category IN (
        'FOOD', 'TRANSPORT', 'UTILITIES', 'ENTERTAINMENT', 'HEALTHCARE', 
        'EDUCATION', 'SHOPPING', 'SUBSCRIPTIONS', 'INSURANCE', 'OTHER'
    );
    
    IF NOT v_valid_categories THEN
        RAISE_APPLICATION_ERROR(-20004, 
            'INVALID_CATEGORY: ' || :NEW.expense_category || 
            ' is not a valid expense category.');
    END IF;
END;
/

-- ============================================================================
-- TRIGGER 6: Auto-create Monthly Budget Record
-- Purpose: Automatically create/update monthly budget tracking for new months
-- ============================================================================

CREATE OR REPLACE TRIGGER trg_auto_create_monthly_budget
BEFORE INSERT ON expense_logs
FOR EACH ROW
DECLARE
    v_budget_exists NUMBER;
    v_month_start   DATE := TRUNC(:NEW.expense_date, 'MM');
BEGIN
    -- Check if monthly budget exists for this user in this month
    SELECT COUNT(*) INTO v_budget_exists
    FROM monthly_budgets
    WHERE user_id = :NEW.user_id
    AND TRUNC(budget_month, 'MM') = v_month_start;
    
    -- If no budget exists, create a default one (150000 monthly limit)
    IF v_budget_exists = 0 THEN
        INSERT INTO monthly_budgets (
            budget_id, user_id, budget_month, monthly_limit, 
            alert_threshold, created_date
        ) VALUES (
            budget_id_seq.NEXTVAL, :NEW.user_id, v_month_start, 150000, 
            80, SYSDATE
        );
    END IF;
    
END;
/

-- ============================================================================
-- TRIGGER 7: Update Last Modified Date on Budget Changes
-- Purpose: Track when budgets are modified
-- ============================================================================

CREATE OR REPLACE TRIGGER trg_update_budget_modified
BEFORE UPDATE ON monthly_budgets
FOR EACH ROW
BEGIN
    :NEW.last_modified_date := SYSDATE;
END;
/

-- ============================================================================
-- TRIGGER 8: Update Last Modified Date on Category Limit Changes
-- Purpose: Track when category limits are modified
-- ============================================================================

CREATE OR REPLACE TRIGGER trg_update_category_limit_modified
BEFORE UPDATE ON category_budget_limits
FOR EACH ROW
BEGIN
    :NEW.last_modified_date := SYSDATE;
END;
/

-- ============================================================================
-- TRIGGER 9: Prevent Savings Goal Completion if Not Met
-- Purpose: Warn before marking a goal as completed
-- ============================================================================

CREATE OR REPLACE TRIGGER trg_validate_savings_goal_completion
BEFORE UPDATE ON savings_goals
FOR EACH ROW
WHEN (NEW.goal_status = 'COMPLETED' AND OLD.goal_status != 'COMPLETED')
BEGIN
    IF :NEW.current_savings < :NEW.goal_amount THEN
        RAISE_APPLICATION_ERROR(-20005, 
            'GOAL_NOT_COMPLETE: Goal savings ' || TO_CHAR(:NEW.current_savings, '9999.99') || 
            ' is less than goal amount ' || TO_CHAR(:NEW.goal_amount, '9999.99'));
    END IF;
END;
/

-- ============================================================================
-- TRIGGER 10: Update Last Login Date
-- Purpose: Track user activity
-- ============================================================================

CREATE OR REPLACE TRIGGER trg_update_last_login
BEFORE UPDATE ON user_accounts
FOR EACH ROW
WHEN (NEW.last_login_date IS NOT NULL)
BEGIN
    :NEW.last_login_date := SYSDATE;
END;
/

-- ============================================================================
-- END OF TRIGGERS CREATION
-- ============================================================================

COMMIT;
