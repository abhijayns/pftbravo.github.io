# Personal Finance Tracker - Complete Project Guide

## 📋 Project Overview

A full-stack **Personal Finance Tracker** application designed with advanced database-level enforcement of financial policies. The system ensures budget compliance, expense tracking, and financial reporting through:

- **Oracle Database**: Strong data integrity with triggers, stored procedures, and complex queries
- **Java Backend**: JDBC-based service layer with business logic
- **HTML/CSS/JavaScript Frontend**: Interactive single-page application
- **Database-Level Enforcement**: Budget limits enforced at database level, not just application level

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    FRONTEND (UI Layer)                       │
│          HTML/CSS/JavaScript - Single Page App              │
│  (Dashboard, Income, Expenses, Budgets, Reports)            │
└──────────────────────┬──────────────────────────────────────┘
                       │ HTTP/REST Requests
┌──────────────────────▼──────────────────────────────────────┐
│                 BACKEND (Business Logic Layer)              │
│              Java + JDBC Service Layer                      │
│  (FinanceService, ExpenseDAO, IncomeDAO, BudgetDAO)        │
└──────────────────────┬──────────────────────────────────────┘
                       │ SQL Calls
┌──────────────────────▼──────────────────────────────────────┐
│              DATABASE (Data & Policy Layer)                 │
│                 Oracle SQL Database                         │
│  Triggers, Stored Procedures, Complex Queries              │
│  ✓ Monthly Budget Enforcement                              │
│  ✓ Category Spending Limits                                │
│  ✓ Data Validation                                         │
│  ✓ Financial Reporting                                     │
└─────────────────────────────────────────────────────────────┘
```

---

## 📁 Project Directory Structure

```
project_bravo/
├── database/
│   ├── 01_schema_creation.sql           # Tables & Sequences
│   ├── 02_triggers_enforcement.sql      # Budget Enforcement Triggers
│   ├── 03_stored_procedures.sql         # Business Logic Procedures
│   ├── 04_complex_queries.sql           # Reporting Views & Queries
│   └── DATABASE_SETUP_GUIDE.md          # Detailed Database Documentation
│
├── backend/
│   └── src/main/java/com/financetracker/
│       ├── database/
│       │   └── DatabaseConnection.java      # Connection Management
│       ├── model/
│       │   ├── User.java                    # User Entity
│       │   ├── Income.java                  # Income Entity
│       │   ├── Expense.java                 # Expense Entity
│       │   ├── Budget.java                  # Budget Entity
│       │   └── SavingsGoal.java             # Savings Goal Entity
│       ├── dao/
│       │   ├── ExpenseDAO.java              # Expense Database Operations
│       │   ├── IncomeDAO.java               # Income Database Operations
│       │   └── BudgetDAO.java               # Budget Database Operations
│       └── service/
│           └── FinanceService.java          # Business Logic Service
│
└── frontend/
    ├── index.html                           # Main UI
    ├── style.css                            # Styling & Responsive Design
    ├── app.js                               # Application Logic & State Management
    └── README.md                            # Frontend Documentation
```

---

## 🚀 Quick Start Guide

### Prerequisites
- Oracle Database 11g or higher
- Java JDK 8 or higher
- Web Browser (Chrome, Firefox, Safari, or Edge)

### Step 1: Database Setup

1. **Connect to Oracle Database**:
```bash
sqlplus /nolog
SQL> CONNECT sys/password AS SYSDBA
```

2. **Create Database User**:
```sql
CREATE USER financetracker IDENTIFIED BY finance123;
GRANT CREATE SESSION TO financetracker;
GRANT CREATE TABLE TO financetracker;
GRANT CREATE PROCEDURE TO financetracker;
GRANT CREATE TRIGGER TO financetracker;
GRANT CREATE SEQUENCE TO financetracker;
GRANT UNLIMITED TABLESPACE TO financetracker;
```

3. **Execute Database Scripts** (in order):
```bash
# Connect as financetracker user
sqlplus financetracker/finance123@localhost

# Run each SQL file in sequence
@/path/to/01_schema_creation.sql
@/path/to/02_triggers_enforcement.sql
@/path/to/03_stored_procedures.sql
@/path/to/04_complex_queries.sql
```

### Step 2: Backend Setup

1. **Add Oracle JDBC Driver**:
   - Download: `ojdbc8.jar` or `ojdbc11.jar`
   - Add to: `backend/lib/` directory
   - Configure in your IDE build path

2. **Update Database Connection** (if needed):
   - Edit: `backend/src/main/java/com/financetracker/database/DatabaseConnection.java`
   - Update credentials if different from setup

3. **Compile Java Code**:
```bash
cd backend
javac -cp "lib/ojdbc8.jar" src/main/java/com/financetracker/**/*.java
```

### Step 3: Frontend Setup

1. **Place Files**: Copy frontend files to web server directory
2. **Open in Browser**: Navigate to `index.html`
3. **Ensure Backend API**: Update `app.js` API endpoints to your backend URL

---

## 💾 Database Schema

### Core Tables

#### User_Accounts
- Stores user credentials and preferences
- Fields: user_id, username, email, password_hash, account_status, currency

#### Income_Logs
- Records all income transactions
- Validated by trigger for category and data integrity
- Fields: income_id, user_id, amount, category, date, source

#### Expense_Logs
- Records all expense transactions
- **Budget enforcement through triggers**
- Fields: expense_id, user_id, amount, category, date, payment_method

#### Monthly_Budgets
- Overall monthly budget limits per user
- Enforced by `trg_enforce_monthly_budget` trigger
- Fields: budget_id, user_id, budget_amount, alert_threshold, budget_month

#### Category_Budget_Limits
- Category-specific spending limits
- Enforced by `trg_enforce_category_limit` trigger
- Fields: category_limit_id, user_id, category, limit, alert_threshold

#### Savings_Goals
- Long-term savings targets
- Auto-updated with proportional surplus allocation
- Fields: goal_id, user_id, goal_name, goal_amount, target_date, status

---

## 🔒 Database-Level Policy Enforcement

### Budget Enforcement Triggers

#### 1. **Monthly Budget Trigger** (`trg_enforce_monthly_budget`)
- **Trigger**: BEFORE INSERT on expense_logs
- **Logic**: 
  - Calculates current month's total expenses
  - Prevents insertion if (current_total + new_expense) > monthly_limit
  - Raises `ORA-20001` error on violation
- **Example**: Monthly limit ₹3,000, current ₹2,900, new ₹200 → BLOCKED

#### 2. **Category Budget Trigger** (`trg_enforce_category_limit`)
- **Trigger**: BEFORE INSERT on expense_logs
- **Logic**: Prevents expenses that exceed category-specific limits
- **Example**: Food limit ₹500, current ₹480, new ₹30 → BLOCKED

#### 3. **Savings Goal Auto-Update** (`trg_update_savings_on_income`)
- **Trigger**: AFTER INSERT on income_logs
- **Logic**: Automatically allocates monthly surplus to active savings goals

#### 4. **Category Validation** (`trg_validate_expense_category`)
- **Trigger**: BEFORE INSERT on expense_logs
- **Logic**: Ensures only valid expense categories are used

---

## 🔧 Stored Procedures

### Core Procedures

#### `sp_add_expense`
```sql
CALL sp_add_expense(
    p_user_id           => 1,
    p_expense_amount    => 250.00,
    p_expense_category  => 'FOOD',
    p_expense_date      => SYSDATE,
    p_description       => 'Groceries',
    p_payment_method    => 'DEBIT_CARD',
    p_status            => :status,
    p_message           => :message,
    p_expense_id        => :expense_id
);
```
- Pre-validates both monthly and category limits
- Returns specific error messages if budget would be exceeded
- Atomic transaction - fails completely if budget violated

#### `sp_add_income`
```sql
CALL sp_add_income(
    p_user_id           => 1,
    p_income_amount     => 50000.00,
    p_income_source     => 'Company ABC',
    p_income_category   => 'SALARY',
    p_income_date       => SYSDATE,
    p_description       => 'Monthly Salary',
    p_status            => :status,
    p_message           => :message
);
```

#### `sp_set_monthly_budget`
```sql
CALL sp_set_monthly_budget(
    p_user_id        => 1,
    p_budget_month   => SYSDATE,
    p_monthly_limit  => 150000.00,
    p_alert_threshold => 80,
    p_status         => :status,
    p_message        => :message
);
```

#### `sp_set_category_limit`
```sql
CALL sp_set_category_limit(
    p_user_id           => 1,
    p_expense_category  => 'FOOD',
    p_category_limit    => 500.00,
    p_alert_threshold   => 75,
    p_status            => :status,
    p_message           => :message
);
```

---

## 📊 Advanced Queries & Reports

### Available Views

1. **v_monthly_category_breakdown**
   - Shows expense distribution by category with % of limit used

2. **v_budget_utilization**
   - Current month budget status across all users

3. **v_income_expense_trend**
   - Monthly income vs expense comparison with net savings

4. **v_alert_dashboard**
   - All budget violations across all users

### Reporting Procedures

- `sp_get_income_breakdown` - Income sources analysis
- `sp_get_budget_alerts` - Categories exceeding limits
- `sp_get_savings_goals_analysis` - Goals progress with health assessment
- `sp_get_budget_variance` - Budgeted vs actual comparison
- `sp_get_spending_patterns` - Daily spending analysis

---

## 🎨 Frontend Features

### Sections

1. **Dashboard**
   - Monthly summary cards (Income, Expenses, Net, Savings Rate)
   - Budget status with visual progress bar
   - Recent transactions feed
   - Month navigation

2. **Income Management**
   - Add income form with category selection
   - Income history with filtering
   - Multiple income sources support

3. **Expense Tracking**
   - Add expense with all details
   - Budget validation at submission
   - Category and payment method selection
   - Expense history view

4. **Budget Management**
   - Set monthly budget limit
   - Set category-specific limits
   - View category spending status
   - Alert threshold configuration

5. **Financial Reports**
   - Monthly financial summary
   - Expense breakdown by category
   - Savings analysis
   - Spending patterns

### Responsive Design
- Mobile-optimized layout
- Touch-friendly forms
- Grid-based cards that adapt to screen size

---

## 🔌 Backend API Integration

### Current Implementation
- Mock data storage in JavaScript
- Local transaction management
- Client-side validation

### Production Implementation
Should implement REST endpoints:

```
POST   /api/income              - Add income
GET    /api/income/:userId/:month - Get incomes
PUT    /api/income/:id          - Update income
DELETE /api/income/:id          - Delete income

POST   /api/expense             - Add expense
GET    /api/expense/:userId/:month - Get expenses
PUT    /api/expense/:id         - Update expense
DELETE /api/expense/:id         - Delete expense

POST   /api/budget              - Set monthly budget
GET    /api/budget/:userId      - Get budgets
POST   /api/budget/category     - Set category limit
GET    /api/summary/:userId/:month - Get financial summary
```

---

## 🧪 Testing

### Database Testing
```sql
-- Test 1: Try to exceed monthly budget
BEGIN
    INSERT INTO expense_logs (...) VALUES (...);
    -- Should raise ORA-20001 if exceed budget
END;
/

-- Test 2: Verify category validation
BEGIN
    INSERT INTO expense_logs (expense_category) VALUES ('INVALID_CATEGORY');
    -- Should raise ORA-20004
END;
/

-- Test 3: Check savings goal auto-update
SELECT * FROM savings_goals WHERE goal_id = 1;
-- Should show updated current_savings after income insertion
```

### Frontend Testing
1. Add multiple transactions
2. Navigate between months
3. Test category limits
4. Verify budget enforcement
5. Check expense breakdown reports

---

## 📈 Performance Optimization

### Database Indexes
- `idx_income_user_date` on (user_id, income_date DESC)
- `idx_expense_user_date` on (user_id, expense_date DESC)
- `idx_expense_category` on (user_id, expense_category)
- `idx_budget_user_month` on (user_id, budget_month DESC)

### Query Optimization
- Always filter by user_id first
- Use TRUNC(..., 'MM') for month-based queries
- Parameterized queries to leverage cursor cache

---

## 🛡️ Security Considerations

1. **Password Hashing**: Never store plain passwords
   - Use bcrypt or PBKDF2 hashing in production

2. **SQL Injection Prevention**:
   - Use parameterized queries (PreparedStatement)
   - All DAOs implement this

3. **CSRF Protection**:
   - Implement token-based protection in production

4. **Data Encryption**:
   - Encrypt sensitive data at rest
   - Use HTTPS for data in transit

5. **User Authentication**:
   - Implement proper login/logout
   - Session management
   - Role-based access control

---

## 📝 Sample Workflow

### Scenario: Monthly Budget Management

1. **Set Budget** (1st of month)
   - User sets monthly limit: ₹150,000
   - Sets category limits: Food ₹500, Transport ₹1,000, etc.
   - Database enforces these limits

2. **Add Income** (Salary arrives)
   - Record salary: ₹50,000
   - Triggers automatically allocate surplus to savings goals
   - Income stored in expense logs

3. **Track Expenses** (Throughout month)
   - Add grocery expense: ₹400 (Food: 400/500 ✓)
   - Add fuel: ₹800 (Transport: 800/1000 ✓)
   - Try to add transport: ₹300
     - Would make Transport: 1100 > 1000 ✗
     - Database REJECTS with error
     - User informed and can adjust

4. **View Reports** (Month end)
   - Dashboard shows all totals
   - Category breakdown visible
   - Savings/deficit calculated
   - Trends identified

---

## 🐛 Troubleshooting

### Common Issues

**Database Connection Error**
- Verify Oracle service is running
- Check credentials in DatabaseConnection.java
- Ensure Oracle JDBC driver is in classpath

**Trigger Not Firing**
- Verify triggers are created: `SELECT * FROM user_triggers;`
- Check trigger syntax: `SELECT * FROM USER_TRIGGER_COLS;`

**Budget Not Enforced**
- Ensure stored procedure is called, not direct INSERT
- Check for disabled triggers
- Verify budget exists for month

**UI Not Loading**
- Check browser console for errors
- Verify all files are in correct directories
- Ensure JavaScript is enabled

---

## 📚 Additional Resources

- [Oracle Database Documentation](https://docs.oracle.com/en/database/)
- [JDBC Documentation](https://docs.oracle.com/javase/tutorial/jdbc/)
- [SQL/PL-SQL User Guide](https://docs.oracle.com/en/database/oracle/oracle-database/21/sqlpg/)

---

## 👥 Team & Support

For issues or enhancement requests:
1. Check the DATABASE_SETUP_GUIDE.md
2. Review this README
3. Examine error messages in database logs
4. Check Java stack traces

---

## 📄 License & Credits

**Personal Finance Tracker** - Full Stack Development Project
- Database Architecture & PL/SQL: Oracle Advanced Features
- Backend: Java JDBC
- Frontend: Modern HTML5/CSS3/JavaScript
- Academic Project: BTech Semester 4, Database Systems

---

## Version History

- **v1.0.0** (March 2026)
  - Initial release
  - Core features: Income, Expense, Budget management
  - Database-level budget enforcement
  - Financial reporting and analysis
  - Responsive UI with real-time updates
