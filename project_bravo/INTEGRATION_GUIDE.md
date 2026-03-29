# Personal Finance Tracker - Integration & Deployment Guide

## 🔗 Integration Overview

This document provides step-by-step guidance on integrating all components of the Personal Finance Tracker system.

---

## 📦 Component Integration

### Component 1: Database Layer
**Location**: `database/` folder
**Responsibility**: Data storage, policy enforcement, reporting

**Files**:
- `01_schema_creation.sql` - Tables, sequences, indexes
- `02_triggers_enforcement.sql` - Budget limit enforcement (10 triggers)
- `03_stored_procedures.sql` - Business logic procedures (6 procedures)
- `04_complex_queries.sql` - Reporting views and queries

**Deployment**:
1. Execute scripts in order using SQL*Plus or Oracle SQL Developer
2. Verify all objects created: `SELECT object_name, object_type FROM user_objects;`
3. Test triggers with sample data
4. Confirm views return correct data

---

### Component 2: Java Backend
**Location**: `backend/src/main/java/com/financetracker/` 
**Responsibility**: Application logic, database communication, business rules

**Packages**:

#### `database/`
- `DatabaseConnection.java`
  - Manages Oracle JDBC connections
  - Singleton pattern for connection pooling
  - Methods: `getConnection()`, `testConnection()`

#### `model/` (Entity Classes)
- `User.java` - User account data
- `Income.java` - Income transaction
- `Expense.java` - Expense transaction
- `Budget.java` - Monthly budget
- `SavingsGoal.java` - Savings goal tracking
- `CategoryBudgetLimit.java` - Category-specific limits

#### `dao/` (Data Access Objects)
- `ExpenseDAO.java`
  - Methods: `addExpense()`, `getExpenseById()`, `getExpensesByUserAndMonth()`, `getCategoryExpenseTotal()`, `getMonthlyExpenseTotal()`, etc.
  - Calls `sp_add_expense` stored procedure for validation
  
- `IncomeDAO.java`
  - Methods: `addIncome()`, `getIncomeById()`, `getIncomeByUserAndMonth()`, `getMonthlyIncomeTotal()`, etc.
  - Calls `sp_add_income` stored procedure
  
- `BudgetDAO.java`
  - Methods: `setMonthlyBudget()`, `getBudgetByUserAndMonth()`, `setCategoryLimit()`, `getCategoryLimit()`, etc.
  - Calls `sp_set_monthly_budget` and `sp_set_category_limit` procedures

#### `service/`
- `FinanceService.java` - Business logic layer
  - Aggregates DAO operations
  - Provides high-level methods: `recordIncome()`, `recordExpense()`, `setMonthlyBudget()`, `getBudgetStatus()`, `getMonthlyFinancialSummary()`, etc.
  - Returns `Map<String, Object>` for frontend compatibility

**Deployment**:
1. Add Oracle JDBC driver to classpath
2. Compile Java source files
3. Create REST API layer (optional for this implementation)
4. Deploy to application server or run as standalone

---

### Component 3: Frontend UI
**Location**: `frontend/` 
**Responsibility**: User interface, interaction, client-side validation

**Files**:

#### `index.html`
- 5 main sections: Dashboard, Income, Expenses, Budgets, Reports
- Form inputs for all transaction types
- Display areas for data and reports
- Month navigation
- Summary cards and visualizations

#### `style.css`
- Modern gradient-based design
- Responsive grid layout
- Mobile-optimized breakpoints
- Interactive hover effects
- Color-coded transaction types

#### `app.js`
- `FinanceTrackerApp` class - Main application controller
- Event listeners for all forms and navigation
- Mock data management (replace with API calls in production)
- Currency formatting
- Message display system
- State management

**Deployment**:
1. Place all files on web server
2. Configure CORS if backend on different domain
3. Update API endpoints in `app.js` if using real backend
4. Set up HTTPS in production
5. Test in multiple browsers

---

## 🔄 Data Flow Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│ USER INTERACTION (Frontend - HTML/CSS/JavaScript)              │
│ ├─ User fills expense form                                     │
│ ├─ Clicks "Add Expense"                                        │
│ └─ Form validation occurs                                      │
└────────────────────┬────────────────────────────────────────────┘
                     │ Form submission with data
                     ▼
┌─────────────────────────────────────────────────────────────────┐
│ APPLICATION LOGIC (Backend - Java Service Layer)               │
│ ├─ FinanceService.recordExpense() called                       │
│ ├─ Validates expense data                                      │
│ ├─ Checks business rules locally                               │
│ └─ Calls ExpenseDAO.addExpense()                               │
└────────────────────┬────────────────────────────────────────────┘
                     │ DAO executes sp_add_expense stored procedure
                     ▼
┌─────────────────────────────────────────────────────────────────┐
│ DATABASE LAYER (Oracle Database)                                │
│ ├─ Stored Procedure: sp_add_expense                             │
│ │  ├─ Validates user exists and is active                      │
│ │  ├─ Checks monthly budget limit (triggers later)             │
│ │  ├─ Checks category limit (triggers later)                   │
│ │  └─ Inserts into expense_logs                                │
│ │                                                               │
│ ├─ Trigger 1: trg_enforce_monthly_budget                       │
│ │  ├─ Fired BEFORE INSERT                                      │
│ │  ├─ Calculates current month total                           │
│ │  └─ Raises error if limit exceeded (ORA-20001)               │
│ │                                                               │
│ ├─ Trigger 2: trg_enforce_category_limit                       │
│ │  ├─ Fired BEFORE INSERT                                      │
│ │  ├─ Checks category-specific limit                           │
│ │  └─ Raises error if exceeded (ORA-20002)                     │
│ │                                                               │
│ ├─ Trigger 3: trg_auto_create_monthly_budget                   │
│ │  └─ Auto-creates default budget for month                    │
│ │                                                               │
│ └─ Transaction Committed if all triggers pass                  │
└────────────────────┬────────────────────────────────────────────┘
                     │ Status & Result returned
                     ▼
┌─────────────────────────────────────────────────────────────────┐
│ RESPONSE PROCESSING (Java)                                      │
│ ├─ DAO catches database exceptions                              │
│ ├─ Formats response with status & message                       │
│ └─ Returns to FinanceService                                    │
└────────────────────┬────────────────────────────────────────────┘
                     │ Success/Error response
                     ▼
┌─────────────────────────────────────────────────────────────────┐
│ UI UPDATE (Frontend JavaScript)                                  │
│ ├─ Receives response from backend                               │
│ ├─ Shows success/error message                                  │
│ ├─ Refreshes transaction list                                   │
│ ├─ Updates budget status                                        │
│ └─ Refreshes dashboard summary                                  │
└─────────────────────────────────────────────────────────────────┘
```

---

## 🧬 Call Flow Examples

### Example 1: Adding an Expense

**Frontend (JavaScript)**:
```javascript
// app.js - submitExpenseForm()
const expense = {
    amount: 250.00,
    category: 'FOOD',
    method: 'DEBIT_CARD',
    date: '2026-03-15',
    description: 'Groceries'
};

const result = this.addExpenseTransaction(expense);
// In production: POST /api/expense with expense data
```

**Backend (Java)**:
```java
// FinanceService.recordExpense()
public Map<String, Object> recordExpense(Expense expense) {
    // Validate
    if (!validateExpense(expense, errorMsg)) {
        return error;
    }
    
    // Call DAO
    if (expenseDAO.addExpense(expense, errorMsg)) {
        return success;
    }
}

// ExpenseDAO.addExpense()
public boolean addExpense(Expense expense, StringBuilder errorMessage) {
    String sql = "{ CALL sp_add_expense(?, ?, ?, ?, ?, ?, ?, ?, ?) }";
    // Execute stored procedure
    // Get status and message from OUT parameters
}
```

**Database (Oracle)**:
```sql
-- sp_add_expense stored procedure
-- 1. Validate user exists
-- 2. Validate amount > 0
-- 3. Validate date not in future
-- 4. Get monthly budget limit
-- 5. Calculate current month total
-- 6. Check if would exceed monthly limit
-- 7. Insert expense
--    (Triggers fire before/after insert)

-- Trigger: trg_enforce_monthly_budget (BEFORE INSERT)
-- Calculates: current_month_total + new_expense
-- If > monthly_limit: RAISE_APPLICATION_ERROR -20001

-- Trigger: trg_enforce_category_limit (BEFORE INSERT)
-- Calculates: category_total + new_expense
-- If > category_limit: RAISE_APPLICATION_ERROR -20002
```

---

## 🔐 Budget Enforcement Flow

```
User attempts to add ₹200 food expense when:
- Monthly limit: ₹3,000
- Already spent: ₹2,900
- Category limit: ₹500
- Category already spent: ₹480

DECISION TREE:
├─ Is amount > 0? ✓ YES
├─ Is date valid? ✓ YES
├─ User exists? ✓ YES
├─ Would monthly total be exceeded?
│  ├─ New total: 2900 + 200 = 3100
│  ├─ Limit: 3000
│  └─ 3100 > 3000? ✓ YES → REJECT (ORA-20001)
│
└─ (Would fail at monthly check before reaching category check)

If monthly was OK, would check:
├─ Would category total be exceeded?
│  ├─ New total: 480 + 200 = 680
│  ├─ Limit: 500
│  └─ 680 > 500? ✓ YES → REJECT (ORA-20002)
```

---

## 📊 Database Query Execution

### Query: Get Monthly Summary

**Frontend Request**:
```javascript
// Get summary for March 2026
const summary = this.getMonthlyFinancialSummary(1, 2026, 3);
```

**Backend Execution** (FinanceService):
```java
public Map<String, Object> getMonthlyFinancialSummary(int userId, int year, int month) {
    // Call DAOs to get data
    double totalIncome = incomeDAO.getMonthlyIncomeTotal(userId, year, month);
    double totalExpenses = expenseDAO.getMonthlyExpenseTotal(userId, year, month);
    
    // Database executes:
    // SELECT SUM(income_amount) FROM income_logs 
    // WHERE user_id = 1 AND EXTRACT(YEAR FROM income_date) = 2026 
    // AND EXTRACT(MONTH FROM income_date) = 3
}
```

**Database Execution** (Oracle):
```sql
-- Uses indexes for fast retrieval
-- idx_income_user_date: (user_id, income_date DESC)
-- Query plan: 
--   1. Use index to find user_id = 1
--   2. Use date range scan for months
--   3. Sum filtered rows
--   4. Return result
```

---

## 🔧 Configuration & Customization

### Database Configuration
**File**: `backend/src/main/java/com/financetracker/database/DatabaseConnection.java`

```java
private static final String DB_URL = "jdbc:oracle:thin:@localhost:1521:XE";
private static final String DB_USER = "financetracker";
private static final String DB_PASSWORD = "finance123"; // CHANGE IN PRODUCTION
```

**To configure**:
1. Update DB_URL with your Oracle server address
2. Update DB_USER and DB_PASSWORD
3. Recompile Java code

### Frontend Configuration
**File**: `frontend/app.js`

```javascript
// Currently uses mock data storage
// In production, update with:
async addExpenseTransaction(expense) {
    const response = await fetch('/api/expense', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(expense)
    });
    return response.json();
}
```

### Category Configuration
**In Database**: Update `Expense.VALID_CATEGORIES` in Java model
**In Frontend**: Update `<select>` options in HTML

---

## ✅ Integration Checklist

- [ ] Oracle Database installed and running
- [ ] Database user created with proper permissions
- [ ] All 4 SQL scripts executed in order
- [ ] No errors in Oracle error logs
- [ ] Oracle JDBC driver added to Java classpath
- [ ] All Java files compiled successfully
- [ ] DatabaseConnection tested and connects successfully
- [ ] Frontend files placed on web server
- [ ] All HTML, CSS, JS files present
- [ ] Frontend loads without console errors
- [ ] Forms can be filled and submitted
- [ ] Backend receives and processes requests
- [ ] Database is updated with new transactions
- [ ] Budget limits are enforced
- [ ] Error messages display correctly
- [ ] Dashboard updates with new data
- [ ] Month navigation works
- [ ] Reports display correctly
- [ ] Mobile responsive design tested
- [ ] Currency formatting works

---

## 🧪 Integration Testing

### Test 1: Database Integrity
```sql
-- Verify all triggers exist
SELECT trigger_name, trigger_type, triggering_event 
FROM user_triggers 
ORDER BY trigger_name;

-- Verify all procedures exist
SELECT object_name, object_type 
FROM user_objects 
WHERE object_type = 'PROCEDURE';
```

### Test 2: Budget Enforcement
```sql
-- Insert test user
INSERT INTO user_accounts (user_id, username, email, password_hash, full_name) 
VALUES (999, 'test_user', 'test@example.com', 'hash', 'Test User');

-- Set monthly budget
EXEC sp_set_monthly_budget(999, SYSDATE, 1000, 80, :status, :msg);

-- Try to add expense exceeding limit
EXEC sp_add_expense(999, 2000, 'FOOD', SYSDATE, 'Test', 'CASH', :s, :m, :id);
-- Should receive ORA-20001 error
```

### Test 3: Frontend Integration
1. Open `index.html` in browser
2. Add income entry
3. Verify appears in Income section
4. Add expense entry
5. Verify appears in Expenses section
6. Set monthly budget
7. Try to exceed budget
8. Verify error message appears
9. View dashboard - all totals correct
10. Navigate months - data updates

---

## 📈 Performance Tuning

### For High Data Volume:
1. Add more indexes on common filter columns
2. Implement pagination in frontend
3. Use partitioned tables in Oracle
4. Implement caching for reports
5. Use views for frequently accessed data

### Optimization Tips:
- Always filter by user_id first (helps with security too)
- Use TRUNC(..., 'MM') for date grouping
- Cache budget limits at application level
- Batch operations when possible
- Archive old transactions (older than 2 years)

---

## 🚀 Deployment Steps

### Development Environment:
```
1. Clone/download project
2. Execute database setup scripts
3. Compile Java code
4. Open frontend in browser
5. Test all functionality
```

### Production Environment:
```
1. Use dedicated Oracle database instance
2. Enable database audit logging
3. Implement user authentication properly
4. Add HTTPS/SSL certificates
5. Configure connection pooling (HikariCP)
6. Implement API rate limiting
7. Set up database backups
8. Deploy to application server (Tomcat/Wildfly)
9. Use reverse proxy (nginx)
10. Implement monitoring and alerting
```

---

## 🆘 Common Integration Issues

### Issue: "Cannot connect to database"
**Solution**: 
- Verify Oracle service running: `lsnrctl status`
- Verify credentials in DatabaseConnection.java
- Verify JDBC driver in classpath

### Issue: "Trigger not firing"
**Solution**:
- Check trigger is enabled: `SELECT status FROM user_triggers;`
- Verify you're calling stored procedure, not direct INSERT
- Check database logs for errors

### Issue: "Frontend not communicating with backend"
**Solution**:
- Verify backend is running and listening
- Check CORS configuration
- Verify API endpoints in app.js match backend routes
- Check browser console for errors

### Issue: "Budget not being enforced"
**Solution**:
- Verify monthly_budgets record exists for the month
- Verify sp_add_expense is being called
- Check trigger error logs in Oracle
- Manually test stored procedure

---

## 📞 Support Resources

- Database: See `database/DATABASE_SETUP_GUIDE.md`
- Java Code: See inline JavaDoc comments
- Frontend: See HTML comments and CSS organization
- Main README: `README.md`

---

## ✨ Next Steps

After successful integration:

1. **Add Authentication**: Implement user login/logout
2. **Add API Layer**: Create REST endpoints
3. **Add Security**: Implement encryption, input validation
4. **Add Export**: CSV/PDF report export
5. **Add Goals**: Implement savings goal tracking
6. **Add Alerts**: Email/SMS notifications for budget alerts
7. **Add Multi-User**: Implement proper multi-tenant support
8. **Add Analytics**: Advanced financial insights and predictions
9. **Add Mobile**: Native mobile apps
10. **Add Testing**: Unit tests and integration tests

---

End of Integration Guide
