-- ============================================================================
-- PERSONAL FINANCE TRACKER - COMPLEX QUERIES & VIEWS
-- Advanced Reporting and Analytics
-- ============================================================================

-- ============================================================================
-- VIEW 1: Monthly Expense Breakdown by Category
-- Purpose: Show expense distribution by category for current month
-- ============================================================================

CREATE OR REPLACE VIEW v_monthly_category_breakdown AS
SELECT 
    e.user_id,
    e.expense_category,
    COUNT(*) as transaction_count,
    SUM(e.expense_amount) as category_total,
    AVG(e.expense_amount) as avg_expense,
    MIN(e.expense_amount) as min_expense,
    MAX(e.expense_amount) as max_expense,
    cb.category_limit,
    ROUND((SUM(e.expense_amount) / NULLIF(cb.category_limit, 0)) * 100, 2) as pct_of_limit
FROM expense_logs e
LEFT JOIN category_budget_limits cb 
    ON e.user_id = cb.user_id 
    AND e.expense_category = cb.expense_category
WHERE TRUNC(e.expense_date, 'MM') = TRUNC(SYSDATE, 'MM')
GROUP BY e.user_id, e.expense_category, cb.category_limit;

-- ============================================================================
-- VIEW 2: Budget Utilization Report
-- Purpose: Show how much of monthly budget is used and remaining
-- ============================================================================

CREATE OR REPLACE VIEW v_budget_utilization AS
SELECT 
    u.user_id,
    u.username,
    mb.monthly_limit,
    COALESCE(SUM(e.expense_amount), 0) as total_expenses,
    (mb.monthly_limit - COALESCE(SUM(e.expense_amount), 0)) as budget_remaining,
    ROUND((COALESCE(SUM(e.expense_amount), 0) / NULLIF(mb.monthly_limit, 0)) * 100, 2) as pct_utilized,
    mb.alert_threshold,
    CASE 
        WHEN (COALESCE(SUM(e.expense_amount), 0) / NULLIF(mb.monthly_limit, 0)) * 100 >= mb.alert_threshold
        THEN 'ALERT'
        ELSE 'OK'
    END as budget_status,
    TRUNC(mb.budget_month, 'MM') as budget_month
FROM user_accounts u
INNER JOIN monthly_budgets mb ON u.user_id = mb.user_id
LEFT JOIN expense_logs e 
    ON u.user_id = e.user_id 
    AND TRUNC(e.expense_date, 'MM') = TRUNC(mb.budget_month, 'MM')
WHERE TRUNC(mb.budget_month, 'MM') = TRUNC(SYSDATE, 'MM')
GROUP BY u.user_id, u.username, mb.monthly_limit, mb.alert_threshold, mb.budget_month;

-- ============================================================================
-- VIEW 3: Income vs Expense Monthly Trend
-- Purpose: Compare income and expenses monthly with net savings
-- ============================================================================

CREATE OR REPLACE VIEW v_income_expense_trend AS
SELECT 
    TRUNC(GREATEST(
        MAX(CASE WHEN il.income_date IS NOT NULL THEN il.income_date END),
        MAX(CASE WHEN el.expense_date IS NOT NULL THEN el.expense_date END)
    ), 'MM') as month,
    il.user_id,
    COALESCE(SUM(il.income_amount), 0) as total_income,
    COALESCE(SUM(el.expense_amount), 0) as total_expenses,
    (COALESCE(SUM(il.income_amount), 0) - COALESCE(SUM(el.expense_amount), 0)) as net_savings
FROM income_logs il
FULL OUTER JOIN expense_logs el 
    ON il.user_id = el.user_id 
    AND TRUNC(il.income_date, 'MM') = TRUNC(el.expense_date, 'MM')
WHERE il.income_date IS NOT NULL OR el.expense_date IS NOT NULL
GROUP BY il.user_id, TRUNC(GREATEST(
    MAX(CASE WHEN il.income_date IS NOT NULL THEN il.income_date END),
    MAX(CASE WHEN el.expense_date IS NOT NULL THEN el.expense_date END)
), 'MM');

-- ============================================================================
-- QUERY 1: Get Monthly Income Breakdown by Source
-- Purpose: Analyze income sources and patterns
-- ============================================================================

CREATE OR REPLACE PROCEDURE sp_get_income_breakdown (
    p_user_id           IN NUMBER,
    p_month             IN DATE
)
AS
    v_month_start       DATE := TRUNC(p_month, 'MM');
BEGIN
    SELECT 
        income_source,
        income_category,
        COUNT(*) as transaction_count,
        SUM(income_amount) as total_income,
        AVG(income_amount) as avg_income,
        MAX(income_amount) as max_income,
        MIN(income_amount) as min_income,
        TO_CHAR(SUM(income_amount), '₹999,999.99') as formatted_total
    FROM income_logs
    WHERE user_id = p_user_id
    AND TRUNC(income_date, 'MM') = v_month_start
    GROUP BY income_source, income_category
    ORDER BY total_income DESC;
END sp_get_income_breakdown;
/

-- ============================================================================
-- QUERY 2: Budget Alert Report - Which Categories Exceeded Limits
-- Purpose: Identify budget violations and alerts
-- ============================================================================

CREATE OR REPLACE PROCEDURE sp_get_budget_alerts (
    p_user_id           IN NUMBER,
    p_month             IN DATE DEFAULT SYSDATE
)
AS
    v_month_start       DATE := TRUNC(p_month, 'MM');
BEGIN
    SELECT 
        cbl.expense_category,
        cbl.category_limit,
        SUM(el.expense_amount) as spent_amount,
        (SUM(el.expense_amount) - cbl.category_limit) as overage,
        ROUND((SUM(el.expense_amount) / NULLIF(cbl.category_limit, 0)) * 100, 2) as pct_of_limit,
        CASE 
            WHEN SUM(el.expense_amount) > cbl.category_limit THEN 'EXCEEDED'
            WHEN (SUM(el.expense_amount) / NULLIF(cbl.category_limit, 0)) * 100 >= cbl.alert_threshold THEN 'ALERT'
            ELSE 'OK'
        END as alert_status,
        COUNT(el.expense_id) as transaction_count
    FROM category_budget_limits cbl
    LEFT JOIN expense_logs el 
        ON cbl.user_id = el.user_id 
        AND cbl.expense_category = el.expense_category
        AND TRUNC(el.expense_date, 'MM') = v_month_start
    WHERE cbl.user_id = p_user_id
    GROUP BY cbl.expense_category, cbl.category_limit, cbl.alert_threshold
    HAVING SUM(el.expense_amount) > (cbl.category_limit * 0.75) -- Show items over 75% of limit
    ORDER BY pct_of_limit DESC;
END sp_get_budget_alerts;
/

-- ============================================================================
-- QUERY 3: Savings Goal Progress Analysis
-- Purpose: Track progress toward savings goals with time analysis
-- ============================================================================

CREATE OR REPLACE PROCEDURE sp_get_savings_goals_analysis (
    p_user_id           IN NUMBER
)
AS
BEGIN
    SELECT 
        goal_id,
        goal_name,
        goal_category,
        goal_amount,
        current_savings,
        (goal_amount - current_savings) as remaining_amount,
        ROUND((current_savings / NULLIF(goal_amount, 0)) * 100, 2) as progress_pct,
        target_date,
        CEIL((target_date - SYSDATE)) as days_remaining,
        ROUND((goal_amount - current_savings) / NULLIF(CEIL((target_date - SYSDATE)), 0), 2) as required_monthly_savings,
        priority,
        goal_status,
        CASE 
            WHEN goal_status = 'COMPLETED' THEN 'COMPLETED'
            WHEN (goal_amount - current_savings) / NULLIF(CEIL((target_date - SYSDATE)), 0) <= 0 THEN 'ON_TRACK'
            ELSE 'AT_RISK'
        END as goal_health,
        created_date
    FROM savings_goals
    WHERE user_id = p_user_id
    AND goal_status = 'ACTIVE'
    ORDER BY priority ASC, target_date ASC;
END sp_get_savings_goals_analysis;
/

-- ============================================================================
-- QUERY 4: Year-to-Date Financial Summary
-- Purpose: Comprehensive year summary with all metrics
-- ============================================================================

CREATE OR REPLACE FUNCTION fn_get_ytd_summary (
    p_user_id NUMBER
)
RETURN SYS_REFCURSOR
IS
    v_cursor SYS_REFCURSOR;
BEGIN
    OPEN v_cursor FOR
    SELECT 
        EXTRACT(YEAR FROM SYSDATE) as year,
        TO_CHAR(SYSDATE, 'YYYY-MM') as month,
        COALESCE(SUM(il.income_amount), 0) as ytd_income,
        COALESCE(SUM(el.expense_amount), 0) as ytd_expenses,
        (COALESCE(SUM(il.income_amount), 0) - COALESCE(SUM(el.expense_amount), 0)) as ytd_net,
        COUNT(DISTINCT il.income_id) as income_transactions,
        COUNT(DISTINCT el.expense_id) as expense_transactions,
        AVG(il.income_amount) as avg_income,
        AVG(el.expense_amount) as avg_expense,
        MAX(il.income_amount) as max_income,
        MAX(el.expense_amount) as max_expense
    FROM income_logs il
    FULL OUTER JOIN expense_logs el 
        ON il.user_id = el.user_id 
        AND EXTRACT(YEAR FROM il.income_date) = EXTRACT(YEAR FROM el.expense_date)
    WHERE (il.user_id = p_user_id OR el.user_id = p_user_id)
    AND EXTRACT(YEAR FROM COALESCE(il.income_date, el.expense_date)) = EXTRACT(YEAR FROM SYSDATE);
    
    RETURN v_cursor;
END fn_get_ytd_summary;
/

-- ============================================================================
-- QUERY 5: Comparison - Actual vs Budgeted Spending
-- Purpose: Show variance analysis between budgeted and actual spending
-- ============================================================================

CREATE OR REPLACE PROCEDURE sp_get_budget_variance (
    p_user_id           IN NUMBER,
    p_month             IN DATE DEFAULT SYSDATE
)
AS
    v_month_start       DATE := TRUNC(p_month, 'MM');
    v_month_end         DATE := LAST_DAY(v_month_start);
BEGIN
    SELECT 
        mb.monthly_limit as budgeted_amount,
        COALESCE(SUM(el.expense_amount), 0) as actual_amount,
        (mb.monthly_limit - COALESCE(SUM(el.expense_amount), 0)) as variance_amount,
        ROUND((COALESCE(SUM(el.expense_amount), 0) / NULLIF(mb.monthly_limit, 0)) * 100, 2) as pct_of_budget,
        CASE 
            WHEN COALESCE(SUM(el.expense_amount), 0) > mb.monthly_limit THEN 'OVER_BUDGET'
            WHEN COALESCE(SUM(el.expense_amount), 0) > (mb.monthly_limit * 0.80) THEN 'NEAR_LIMIT'
            ELSE 'UNDER_BUDGET'
        END as budget_status,
        COUNT(el.expense_id) as transaction_count,
        TO_CHAR(mb.budget_month, 'YYYY-MM') as budget_month
    FROM monthly_budgets mb
    LEFT JOIN expense_logs el 
        ON mb.user_id = el.user_id 
        AND TRUNC(el.expense_date, 'MM') = v_month_start
    WHERE mb.user_id = p_user_id
    AND TRUNC(mb.budget_month, 'MM') = v_month_start
    GROUP BY mb.monthly_limit, mb.budget_month;
END sp_get_budget_variance;
/

-- ============================================================================
-- QUERY 6: Top Spending Days/Categories Pattern Analysis
-- Purpose: Identify spending patterns and anomalies
-- ============================================================================

CREATE OR REPLACE PROCEDURE sp_get_spending_patterns (
    p_user_id           IN NUMBER,
    p_month             IN DATE DEFAULT SYSDATE
)
AS
    v_month_start       DATE := TRUNC(p_month, 'MM');
BEGIN
    SELECT 
        TRUNC(expense_date) as expense_day,
        COUNT(*) as num_transactions,
        SUM(expense_amount) as daily_total,
        AVG(expense_amount) as avg_per_transaction,
        TO_CHAR(SUM(expense_amount), '₹999,999.99') as formatted_total,
        TO_CHAR(expense_date, 'Day') as day_of_week
    FROM expense_logs
    WHERE user_id = p_user_id
    AND TRUNC(expense_date, 'MM') = v_month_start
    GROUP BY TRUNC(expense_date)
    ORDER BY daily_total DESC;
END sp_get_spending_patterns;
/

-- ============================================================================
-- QUERY 7: Alert Dashboard - All Budget Violations
-- Purpose: Single query to see all violations at a glance
-- ============================================================================

CREATE OR REPLACE VIEW v_alert_dashboard AS
SELECT 
    mbl.user_id,
    'MONTHLY_BUDGET' as alert_type,
    'Budget Limit Reached' as alert_message,
    ROUND((SUM(el.expense_amount) / mb.monthly_limit) * 100, 2) as utilization_pct,
    mb.monthly_limit as limit_amount,
    SUM(el.expense_amount) as spent_amount,
    mb.alert_threshold
FROM monthly_budgets mb
LEFT JOIN expense_logs el 
    ON mb.user_id = el.user_id 
    AND TRUNC(el.expense_date, 'MM') = TRUNC(mb.budget_month, 'MM')
WHERE TRUNC(mb.budget_month, 'MM') = TRUNC(SYSDATE, 'MM')
GROUP BY mb.user_id, mb.monthly_limit, mb.alert_threshold
HAVING (SUM(el.expense_amount) / NULLIF(mb.monthly_limit, 0)) * 100 >= 80
UNION ALL
SELECT 
    cbl.user_id,
    'CATEGORY_LIMIT' as alert_type,
    'Category Limit: ' || cbl.expense_category as alert_message,
    ROUND((SUM(el.expense_amount) / cbl.category_limit) * 100, 2) as utilization_pct,
    cbl.category_limit,
    SUM(el.expense_amount),
    cbl.alert_threshold
FROM category_budget_limits cbl
LEFT JOIN expense_logs el 
    ON cbl.user_id = el.user_id 
    AND cbl.expense_category = el.expense_category
    AND TRUNC(el.expense_date, 'MM') = TRUNC(SYSDATE, 'MM')
GROUP BY cbl.user_id, cbl.category_limit, cbl.expense_category, cbl.alert_threshold
HAVING (SUM(el.expense_amount) / NULLIF(cbl.category_limit, 0)) * 100 >= 75;

-- ============================================================================
-- END OF VIEWS AND QUERIES
-- ============================================================================

COMMIT;
