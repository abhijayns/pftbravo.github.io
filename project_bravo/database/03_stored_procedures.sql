-- ============================================================================
-- PERSONAL FINANCE TRACKER - PL/SQL STORED PROCEDURES
-- Core Backend Business Logic and Data Validation
-- ============================================================================

-- ============================================================================
-- PROCEDURE 1: Add Income Entry with Validation
-- Purpose: Insert income with full validation and error handling
-- ============================================================================

CREATE OR REPLACE PROCEDURE sp_add_income (
    p_user_id           IN NUMBER,
    p_income_amount     IN NUMBER,
    p_income_source     IN VARCHAR2,
    p_income_category   IN VARCHAR2,
    p_income_date       IN DATE,
    p_description       IN VARCHAR2,
    p_status            OUT VARCHAR2,
    p_message           OUT VARCHAR2
)
IS
    v_income_id         NUMBER;
    v_user_exists       NUMBER;
BEGIN
    -- Validate user exists
    SELECT COUNT(*) INTO v_user_exists
    FROM user_accounts
    WHERE user_id = p_user_id
    AND account_status = 'ACTIVE';
    
    IF v_user_exists = 0 THEN
        p_status := 'FAILED';
        p_message := 'User not found or account is inactive.';
        RETURN;
    END IF;
    
    -- Validate amount
    IF p_income_amount <= 0 THEN
        p_status := 'FAILED';
        p_message := 'Income amount must be greater than 0.';
        RETURN;
    END IF;
    
    -- Validate income date
    IF p_income_date > SYSDATE THEN
        p_status := 'FAILED';
        p_message := 'Income date cannot be in the future.';
        RETURN;
    END IF;
    
    -- Insert income
    v_income_id := income_id_seq.NEXTVAL;
    
    INSERT INTO income_logs (
        income_id, user_id, income_amount, income_source, 
        income_category, income_date, description, created_date
    ) VALUES (
        v_income_id, p_user_id, p_income_amount, p_income_source,
        p_income_category, p_income_date, p_description, SYSDATE
    );
    
    -- Update user monthly income goal tracking
    UPDATE user_accounts
    SET last_login_date = SYSDATE
    WHERE user_id = p_user_id;
    
    COMMIT;
    
    p_status := 'SUCCESS';
    p_message := 'Income entry added successfully. Income ID: ' || v_income_id;
    
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        p_status := 'FAILED';
        p_message := 'Error adding income: ' || SQLERRM;
END sp_add_income;
/

-- ============================================================================
-- PROCEDURE 2: Add Expense Entry with Full Validation
-- Purpose: Insert expense with budget enforcement and all validations
-- ============================================================================

CREATE OR REPLACE PROCEDURE sp_add_expense (
    p_user_id           IN NUMBER,
    p_expense_amount    IN NUMBER,
    p_expense_category  IN VARCHAR2,
    p_expense_date      IN DATE,
    p_description       IN VARCHAR2,
    p_payment_method    IN VARCHAR2,
    p_status            OUT VARCHAR2,
    p_message           OUT VARCHAR2,
    p_expense_id        OUT NUMBER
)
IS
    v_expense_id        NUMBER;
    v_user_exists       NUMBER;
    v_monthly_limit     NUMBER(12,2);
    v_current_total     NUMBER(12,2);
    v_category_limit    NUMBER(12,2);
    v_cat_current_total NUMBER(12,2);
    v_month_start       DATE;
BEGIN
    -- Validate user exists
    SELECT COUNT(*) INTO v_user_exists
    FROM user_accounts
    WHERE user_id = p_user_id
    AND account_status = 'ACTIVE';
    
    IF v_user_exists = 0 THEN
        p_status := 'FAILED';
        p_message := 'User not found or account is inactive.';
        p_expense_id := -1;
        RETURN;
    END IF;
    
    -- Validate amount
    IF p_expense_amount <= 0 THEN
        p_status := 'FAILED';
        p_message := 'Expense amount must be greater than 0.';
        p_expense_id := -1;
        RETURN;
    END IF;
    
    -- Validate expense date
    IF p_expense_date > SYSDATE THEN
        p_status := 'FAILED';
        p_message := 'Expense date cannot be in the future.';
        p_expense_id := -1;
        RETURN;
    END IF;
    
    -- Get month start for budget calculation
    v_month_start := TRUNC(p_expense_date, 'MM');
    
    -- Check monthly budget limit
    BEGIN
        SELECT monthly_limit INTO v_monthly_limit
        FROM monthly_budgets
        WHERE user_id = p_user_id
        AND TRUNC(budget_month, 'MM') = v_month_start;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            v_monthly_limit := 999999999; -- No limit
    END;
    
    -- Get current month total
    SELECT NVL(SUM(expense_amount), 0) INTO v_current_total
    FROM expense_logs
    WHERE user_id = p_user_id
    AND TRUNC(expense_date, 'MM') = v_month_start;
    
    -- Check if monthly budget would be exceeded
    IF (v_current_total + p_expense_amount) > v_monthly_limit THEN
        p_status := 'FAILED';
        p_message := 'Monthly budget limit would be exceeded. Limit: ₹' || 
                    TO_CHAR(v_monthly_limit, '9999.99') || ' Current: ₹' || 
                    TO_CHAR(v_current_total, '9999.99');
        p_expense_id := -1;
        RETURN;
    END IF;
    
    -- Check category budget limit
    BEGIN
        SELECT category_limit INTO v_category_limit
        FROM category_budget_limits
        WHERE user_id = p_user_id
        AND expense_category = p_expense_category;
        
        -- Get current category total
        SELECT NVL(SUM(expense_amount), 0) INTO v_cat_current_total
        FROM expense_logs
        WHERE user_id = p_user_id
        AND expense_category = p_expense_category
        AND TRUNC(expense_date, 'MM') = v_month_start;
        
        IF (v_cat_current_total + p_expense_amount) > v_category_limit THEN
            p_status := 'FAILED';
            p_message := 'Category budget limit for ' || p_expense_category || 
                        ' would be exceeded. Limit: ₹' || TO_CHAR(v_category_limit, '9999.99') || 
                        ' Current: ₹' || TO_CHAR(v_cat_current_total, '9999.99');
            p_expense_id := -1;
            RETURN;
        END IF;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            NULL; -- No category limit defined
    END;
    
    -- Insert expense
    v_expense_id := expense_id_seq.NEXTVAL;
    
    INSERT INTO expense_logs (
        expense_id, user_id, expense_amount, expense_category,
        expense_date, description, payment_method, created_date, budget_enforced
    ) VALUES (
        v_expense_id, p_user_id, p_expense_amount, p_expense_category,
        p_expense_date, p_description, p_payment_method, SYSDATE, 'Y'
    );
    
    COMMIT;
    
    p_status := 'SUCCESS';
    p_message := 'Expense recorded successfully. Expense ID: ' || v_expense_id;
    p_expense_id := v_expense_id;
    
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        p_status := 'FAILED';
        p_message := 'Error adding expense: ' || SQLERRM;
        p_expense_id := -1;
END sp_add_expense;
/

-- ============================================================================
-- PROCEDURE 3: Set Monthly Budget for User
-- Purpose: Create or update monthly budget limit
-- ============================================================================

CREATE OR REPLACE PROCEDURE sp_set_monthly_budget (
    p_user_id           IN NUMBER,
    p_budget_month      IN DATE,
    p_monthly_limit     IN NUMBER,
    p_alert_threshold   IN NUMBER DEFAULT 80,
    p_status            OUT VARCHAR2,
    p_message           OUT VARCHAR2
)
IS
    v_budget_id         NUMBER;
    v_exists            NUMBER;
    v_month_start       DATE := TRUNC(p_budget_month, 'MM');
BEGIN
    -- Validate user exists
    SELECT COUNT(*) INTO v_exists
    FROM user_accounts
    WHERE user_id = p_user_id;
    
    IF v_exists = 0 THEN
        p_status := 'FAILED';
        p_message := 'User not found.';
        RETURN;
    END IF;
    
    -- Validate amount
    IF p_monthly_limit <= 0 THEN
        p_status := 'FAILED';
        p_message := 'Monthly limit must be greater than 0.';
        RETURN;
    END IF;
    
    -- Validate threshold
    IF p_alert_threshold < 1 OR p_alert_threshold > 100 THEN
        p_status := 'FAILED';
        p_message := 'Alert threshold must be between 1 and 100.';
        RETURN;
    END IF;
    
    -- Check if budget exists
    SELECT COUNT(*) INTO v_exists
    FROM monthly_budgets
    WHERE user_id = p_user_id
    AND TRUNC(budget_month, 'MM') = v_month_start;
    
    IF v_exists > 0 THEN
        -- Update existing budget
        UPDATE monthly_budgets
        SET monthly_limit = p_monthly_limit,
            alert_threshold = p_alert_threshold,
            last_modified_date = SYSDATE
        WHERE user_id = p_user_id
        AND TRUNC(budget_month, 'MM') = v_month_start;
        
        p_status := 'SUCCESS';
        p_message := 'Monthly budget updated successfully.';
    ELSE
        -- Insert new budget
        v_budget_id := budget_id_seq.NEXTVAL;
        
        INSERT INTO monthly_budgets (
            budget_id, user_id, budget_month, monthly_limit,
            alert_threshold, created_date
        ) VALUES (
            v_budget_id, p_user_id, v_month_start, p_monthly_limit,
            p_alert_threshold, SYSDATE
        );
        
        p_status := 'SUCCESS';
        p_message := 'Monthly budget created successfully. Budget ID: ' || v_budget_id;
    END IF;
    
    COMMIT;
    
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        p_status := 'FAILED';
        p_message := 'Error setting monthly budget: ' || SQLERRM;
END sp_set_monthly_budget;
/

-- ============================================================================
-- PROCEDURE 4: Set Category-Specific Budget Limit
-- Purpose: Create or update category budget limit
-- ============================================================================

CREATE OR REPLACE PROCEDURE sp_set_category_limit (
    p_user_id           IN NUMBER,
    p_expense_category  IN VARCHAR2,
    p_category_limit    IN NUMBER,
    p_alert_threshold   IN NUMBER DEFAULT 75,
    p_status            OUT VARCHAR2,
    p_message           OUT VARCHAR2
)
IS
    v_limit_id          NUMBER;
    v_exists            NUMBER;
BEGIN
    -- Validate user exists
    SELECT COUNT(*) INTO v_exists
    FROM user_accounts
    WHERE user_id = p_user_id;
    
    IF v_exists = 0 THEN
        p_status := 'FAILED';
        p_message := 'User not found.';
        RETURN;
    END IF;
    
    -- Validate amount
    IF p_category_limit <= 0 THEN
        p_status := 'FAILED';
        p_message := 'Category limit must be greater than 0.';
        RETURN;
    END IF;
    
    -- Validate threshold
    IF p_alert_threshold < 1 OR p_alert_threshold > 100 THEN
        p_status := 'FAILED';
        p_message := 'Alert threshold must be between 1 and 100.';
        RETURN;
    END IF;
    
    -- Check if limit exists
    SELECT COUNT(*) INTO v_exists
    FROM category_budget_limits
    WHERE user_id = p_user_id
    AND expense_category = p_expense_category;
    
    IF v_exists > 0 THEN
        -- Update existing limit
        UPDATE category_budget_limits
        SET category_limit = p_category_limit,
            alert_threshold = p_alert_threshold,
            last_modified_date = SYSDATE
        WHERE user_id = p_user_id
        AND expense_category = p_expense_category;
        
        p_status := 'SUCCESS';
        p_message := 'Category limit updated successfully.';
    ELSE
        -- Insert new limit
        v_limit_id := category_limit_id_seq.NEXTVAL;
        
        INSERT INTO category_budget_limits (
            category_limit_id, user_id, expense_category, category_limit,
            alert_threshold, created_date
        ) VALUES (
            v_limit_id, p_user_id, p_expense_category, p_category_limit,
            p_alert_threshold, SYSDATE
        );
        
        p_status := 'SUCCESS';
        p_message := 'Category limit set successfully. Limit ID: ' || v_limit_id;
    END IF;
    
    COMMIT;
    
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        p_status := 'FAILED';
        p_message := 'Error setting category limit: ' || SQLERRM;
END sp_set_category_limit;
/

-- ============================================================================
-- PROCEDURE 5: Create Savings Goal
-- Purpose: Create a new savings goal for the user
-- ============================================================================

CREATE OR REPLACE PROCEDURE sp_create_savings_goal (
    p_user_id           IN NUMBER,
    p_goal_name         IN VARCHAR2,
    p_goal_amount       IN NUMBER,
    p_target_date       IN DATE,
    p_goal_category     IN VARCHAR2,
    p_priority          IN NUMBER,
    p_status            OUT VARCHAR2,
    p_message           OUT VARCHAR2,
    p_goal_id           OUT NUMBER
)
IS
    v_goal_id           NUMBER;
    v_user_exists       NUMBER;
BEGIN
    -- Validate user exists
    SELECT COUNT(*) INTO v_user_exists
    FROM user_accounts
    WHERE user_id = p_user_id;
    
    IF v_user_exists = 0 THEN
        p_status := 'FAILED';
        p_message := 'User not found.';
        p_goal_id := -1;
        RETURN;
    END IF;
    
    -- Validate goal amount
    IF p_goal_amount <= 0 THEN
        p_status := 'FAILED';
        p_message := 'Goal amount must be greater than 0.';
        p_goal_id := -1;
        RETURN;
    END IF;
    
    -- Validate target date
    IF p_target_date <= SYSDATE THEN
        p_status := 'FAILED';
        p_message := 'Target date must be in the future.';
        p_goal_id := -1;
        RETURN;
    END IF;
    
    -- Validate priority
    IF p_priority < 1 OR p_priority > 5 THEN
        p_status := 'FAILED';
        p_message := 'Priority must be between 1 and 5.';
        p_goal_id := -1;
        RETURN;
    END IF;
    
    -- Create goal
    v_goal_id := goal_id_seq.NEXTVAL;
    
    INSERT INTO savings_goals (
        goal_id, user_id, goal_name, goal_amount, current_savings,
        target_date, goal_category, priority, created_date
    ) VALUES (
        v_goal_id, p_user_id, p_goal_name, p_goal_amount, 0,
        p_target_date, p_goal_category, p_priority, SYSDATE
    );
    
    COMMIT;
    
    p_status := 'SUCCESS';
    p_message := 'Savings goal created successfully. Goal ID: ' || v_goal_id;
    p_goal_id := v_goal_id;
    
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        p_status := 'FAILED';
        p_message := 'Error creating savings goal: ' || SQLERRM;
        p_goal_id := -1;
END sp_create_savings_goal;
/

-- ============================================================================
-- PROCEDURE 6: Get Monthly Financial Summary
-- Purpose: Generate monthly income, expense, and budget summary for user
-- ============================================================================

CREATE OR REPLACE PROCEDURE sp_get_monthly_summary (
    p_user_id           IN NUMBER,
    p_month              IN DATE,
    p_total_income      OUT NUMBER,
    p_total_expenses    OUT NUMBER,
    p_net_balance       OUT NUMBER,
    p_monthly_limit     OUT NUMBER,
    p_budget_remaining  OUT NUMBER,
    p_status            OUT VARCHAR2
)
IS
    v_month_start       DATE;
    v_user_exists       NUMBER;
BEGIN
    v_month_start := TRUNC(p_month, 'MM');
    
    -- Validate user exists
    SELECT COUNT(*) INTO v_user_exists
    FROM user_accounts
    WHERE user_id = p_user_id;
    
    IF v_user_exists = 0 THEN
        p_status := 'FAILED';
        RETURN;
    END IF;
    
    -- Get total income for month
    SELECT NVL(SUM(income_amount), 0) INTO p_total_income
    FROM income_logs
    WHERE user_id = p_user_id
    AND TRUNC(income_date, 'MM') = v_month_start;
    
    -- Get total expenses for month
    SELECT NVL(SUM(expense_amount), 0) INTO p_total_expenses
    FROM expense_logs
    WHERE user_id = p_user_id
    AND TRUNC(expense_date, 'MM') = v_month_start;
    
    -- Calculate net balance
    p_net_balance := p_total_income - p_total_expenses;
    
    -- Get monthly budget limit
    BEGIN
        SELECT monthly_limit INTO p_monthly_limit
        FROM monthly_budgets
        WHERE user_id = p_user_id
        AND TRUNC(budget_month, 'MM') = v_month_start;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            p_monthly_limit := NULL;
    END;
    
    -- Calculate budget remaining
    IF p_monthly_limit IS NOT NULL THEN
        p_budget_remaining := p_monthly_limit - p_total_expenses;
    END IF;
    
    p_status := 'SUCCESS';
    
EXCEPTION
    WHEN OTHERS THEN
        p_status := 'FAILED';
END sp_get_monthly_summary;
/

-- ============================================================================
-- END OF PROCEDURES CREATION
-- ============================================================================

COMMIT;
