// ============================================================================
// Personal Finance Tracker - Main Application Logic
// ============================================================================

class FinanceTrackerApp {
    constructor() {
        this.currentMonth = new Date();
        this.userId = 1; // Default user - in production, this would be from login
        this.expenses = [];
        this.incomes = [];
        this.categoryLimits = {};
        
        this.init();
    }

    // ==================== INITIALIZATION ====================

    init() {
        this.setupEventListeners();
        this.setDefaultDateValues();
        this.loadDashboard();
    }

    setupEventListeners() {
        // Navigation
        document.querySelectorAll('.nav-btn').forEach(btn => {
            btn.addEventListener('click', (e) => this.switchSection(e.target));
        });

        // Month navigation
        document.getElementById('prevMonth').addEventListener('click', () => this.previousMonth());
        document.getElementById('nextMonth').addEventListener('click', () => this.nextMonth());

        // Forms
        document.getElementById('incomeForm').addEventListener('submit', (e) => this.submitIncomeForm(e));
        document.getElementById('expenseForm').addEventListener('submit', (e) => this.submitExpenseForm(e));
        document.getElementById('budgetForm').addEventListener('submit', (e) => this.submitBudgetForm(e));
        document.getElementById('categoryLimitForm').addEventListener('submit', (e) => this.submitCategoryLimitForm(e));
    }

    setDefaultDateValues() {
        const today = new Date();
        const dateStr = today.toISOString().split('T')[0];
        document.getElementById('incomeDate').value = dateStr;
        document.getElementById('expenseDate').value = dateStr;
    }

    // ==================== SECTION NAVIGATION ====================

    switchSection(btn) {
        // Deactivate all buttons and sections
        document.querySelectorAll('.nav-btn').forEach(b => b.classList.remove('active'));
        document.querySelectorAll('.content-section').forEach(s => s.classList.remove('active'));

        // Activate selected button and section
        btn.classList.add('active');
        const sectionId = btn.getAttribute('data-section');
        document.getElementById(sectionId).classList.add('active');

        // Load data specific to section
        if (sectionId === 'dashboard') {
            this.loadDashboard();
        } else if (sectionId === 'income') {
            this.loadIncomeHistory();
        } else if (sectionId === 'expenses') {
            this.loadExpenseHistory();
        } else if (sectionId === 'reports') {
            this.loadReports();
        }
    }

    // ==================== DATE MANAGEMENT ====================

    previousMonth() {
        this.currentMonth = new Date(this.currentMonth.getFullYear(), this.currentMonth.getMonth() - 1, 1);
        this.updateMonthDisplay();
        this.loadDashboard();
    }

    nextMonth() {
        this.currentMonth = new Date(this.currentMonth.getFullYear(), this.currentMonth.getMonth() + 1, 1);
        this.updateMonthDisplay();
        this.loadDashboard();
    }

    updateMonthDisplay() {
        const options = { year: 'numeric', month: 'long' };
        document.getElementById('currentMonth').textContent = 
            this.currentMonth.toLocaleDateString('en-US', options);
    }

    // ==================== DASHBOARD ====================

    loadDashboard() {
        this.updateMonthDisplay();
        this.updateSummaryCards();
        this.updateBudgetStatus();
        this.loadRecentTransactions();
    }

    updateSummaryCards() {
        const year = this.currentMonth.getFullYear();
        const month = this.currentMonth.getMonth() + 1;

        // Simulate API calls to backend
        const incomeData = this.getMonthlyIncome(year, month);
        const expenseData = this.getMonthlyExpenses(year, month);
        const netBalance = incomeData - expenseData;
        const savingsRate = incomeData > 0 ? ((netBalance / incomeData) * 100).toFixed(2) : 0;

        // Update card values
        this.updateCardValue('totalIncome', incomeData);
        this.updateCardValue('totalExpenses', expenseData);
        this.updateCardValue('netBalance', netBalance);
        document.getElementById('savingsRate').textContent = `${savingsRate}%`;

        // Update report sections too
        document.getElementById('reportIncome').textContent = this.formatCurrency(incomeData);
        document.getElementById('reportExpenses').textContent = this.formatCurrency(expenseData);
        document.getElementById('reportSavings').textContent = this.formatCurrency(netBalance);
        document.getElementById('reportSavingsRate').textContent = `${savingsRate}%`;
    }

    updateCardValue(elementId, value) {
        const element = document.getElementById(elementId);
        const isExpense = elementId === 'totalExpenses' || value < 0;
        element.textContent = this.formatCurrency(Math.abs(value));
        element.style.color = isExpense && value > 0 ? '#ff6a00' : '#11998e';
    }

    updateBudgetStatus() {
        const year = this.currentMonth.getFullYear();
        const month = this.currentMonth.getMonth() + 1;
        
        const budgetData = this.getBudgetStatus(year, month);
        
        if (budgetData) {
            const percentage = (budgetData.spent / budgetData.limit * 100);
            document.getElementById('budgetUsedBar').style.width = Math.min(percentage, 100) + '%';
            document.getElementById('budgetSpent').textContent = 
                `${this.formatCurrency(budgetData.spent)} / ${this.formatCurrency(budgetData.limit)}`;
            document.getElementById('budgetRemaining').textContent = 
                `${this.formatCurrency(budgetData.remaining)} remaining`;
        }
    }

    loadRecentTransactions() {
        const year = this.currentMonth.getFullYear();
        const month = this.currentMonth.getMonth() + 1;
        
        const allTransactions = [
            ...this.getAllTransactions(year, month)
        ];

        // Sort by date, most recent first, limit to 5
        allTransactions.sort((a, b) => new Date(b.date) - new Date(a.date));
        const recent = allTransactions.slice(0, 5);

        const container = document.getElementById('recentTransactions');
        
        if (recent.length === 0) {
            container.innerHTML = '<p class="empty-message">No transactions yet</p>';
            return;
        }

        container.innerHTML = recent.map(t => `
            <div class="transaction-item ${t.type}-item">
                <div class="transaction-info">
                    <div class="transaction-category">${t.category}</div>
                    <div class="transaction-details">${t.description || ''} • ${t.date}</div>
                </div>
                <div class="transaction-amount">${t.type === 'income' ? '+' : '-'}${this.formatCurrency(t.amount)}</div>
            </div>
        `).join('');
    }

    // ==================== INCOME OPERATIONS ====================

    loadIncomeHistory() {
        const year = this.currentMonth.getFullYear();
        const month = this.currentMonth.getMonth() + 1;
        
        const incomes = this.getIncomeList(year, month);
        
        const container = document.getElementById('incomeList');
        
        if (incomes.length === 0) {
            container.innerHTML = '<p class="empty-message">No income records yet</p>';
            return;
        }

        container.innerHTML = incomes.map(income => `
            <div class="transaction-item income-item">
                <div class="transaction-info">
                    <div class="transaction-category">${income.source} (${income.category})</div>
                    <div class="transaction-details">${income.description || 'No description'} • ${income.date}</div>
                </div>
                <div class="transaction-amount">+${this.formatCurrency(income.amount)}</div>
            </div>
        `).join('');
    }

    submitIncomeForm(e) {
        e.preventDefault();
        
        const income = {
            amount: parseFloat(document.getElementById('incomeAmount').value),
            source: document.getElementById('incomeSource').value,
            category: document.getElementById('incomeCategory').value,
            date: document.getElementById('incomeDate').value,
            description: document.getElementById('incomeDescription').value
        };

        // Call API to save income
        if (this.addIncomeTransaction(income)) {
            this.showMessage('Income added successfully!', 'success', 'expenseMessage');
            document.getElementById('incomeForm').reset();
            this.setDefaultDateValues();
            this.loadIncomeHistory();
            this.updateDashboard();
        } else {
            this.showMessage('Failed to add income', 'error', 'expenseMessage');
        }
    }

    // ==================== EXPENSE OPERATIONS ====================

    loadExpenseHistory() {
        const year = this.currentMonth.getFullYear();
        const month = this.currentMonth.getMonth() + 1;
        
        const expenses = this.getExpenseList(year, month);
        
        const container = document.getElementById('expenseList');
        
        if (expenses.length === 0) {
            container.innerHTML = '<p class="empty-message">No expenses recorded yet</p>';
            return;
        }

        container.innerHTML = expenses.map(expense => `
            <div class="transaction-item expense-item">
                <div class="transaction-info">
                    <div class="transaction-category">${expense.category} (${expense.method})</div>
                    <div class="transaction-details">${expense.description || 'No description'} • ${expense.date}</div>
                </div>
                <div class="transaction-amount">-${this.formatCurrency(expense.amount)}</div>
            </div>
        `).join('');
    }

    submitExpenseForm(e) {
        e.preventDefault();
        
        const expense = {
            amount: parseFloat(document.getElementById('expenseAmount').value),
            category: document.getElementById('expenseCategory').value,
            method: document.getElementById('paymentMethod').value,
            date: document.getElementById('expenseDate').value,
            description: document.getElementById('expenseDescription').value
        };

        // Validate against category limit if set
        const categoryLimit = this.categoryLimits[expense.category];
        if (categoryLimit) {
            const currentSpent = this.getCategorySpent(expense.category);
            if (currentSpent + expense.amount > categoryLimit) {
                this.showMessage(
                    `Budget exceeded for ${expense.category}! Limit: ${this.formatCurrency(categoryLimit)}, Current: ${this.formatCurrency(currentSpent)}`,
                    'error',
                    'expenseMessage'
                );
                return;
            }
        }

        // Call API to save expense
        if (this.addExpenseTransaction(expense)) {
            this.showMessage('Expense recorded successfully!', 'success', 'expenseMessage');
            document.getElementById('expenseForm').reset();
            this.setDefaultDateValues();
            this.loadExpenseHistory();
            this.updateDashboard();
        } else {
            this.showMessage('Failed to add expense', 'error', 'expenseMessage');
        }
    }

    // ==================== BUDGET OPERATIONS ====================

    submitBudgetForm(e) {
        e.preventDefault();
        
        const budget = {
            limit: parseFloat(document.getElementById('monthlyLimit').value),
            threshold: parseInt(document.getElementById('alertThreshold').value)
        };

        if (this.setMonthlyBudget(budget)) {
            this.showMessage('Budget set successfully!', 'success', 'expenseMessage');
            this.loadDashboard();
        } else {
            this.showMessage('Failed to set budget', 'error', 'expenseMessage');
        }
    }

    submitCategoryLimitForm(e) {
        e.preventDefault();
        
        const category = document.getElementById('categorySelect').value;
        const limit = parseFloat(document.getElementById('categoryLimit').value);

        if (this.setCategoryLimit(category, limit)) {
            this.showMessage(`${category} limit set successfully!`, 'success', 'expenseMessage');
            this.loadCategoryBudgets();
        } else {
            this.showMessage('Failed to set category limit', 'error', 'expenseMessage');
        }
    }

    loadCategoryBudgets() {
        const container = document.getElementById('categoryBudgets');
        const categories = Object.keys(this.categoryLimits);

        if (categories.length === 0) {
            container.innerHTML = '<p class="empty-message">No category limits set yet</p>';
            return;
        }

        const year = this.currentMonth.getFullYear();
        const month = this.currentMonth.getMonth() + 1;

        container.innerHTML = categories.map(category => {
            const limit = this.categoryLimits[category];
            const spent = this.getCategorySpent(category, year, month);
            const percentage = (spent / limit * 100);
            const statusClass = percentage >= 100 ? 'alert' : percentage >= 75 ? 'warning' : '';

            return `
                <div class="category-item">
                    <div class="category-header">
                        <span class="category-name">${category}</span>
                        <span class="category-amount">${this.formatCurrency(spent)} / ${this.formatCurrency(limit)}</span>
                    </div>
                    <div class="category-progress-bar">
                        <div class="category-progress ${statusClass}" style="width: ${Math.min(percentage, 100)}%"></div>
                    </div>
                </div>
            `;
        }).join('');
    }

    // ==================== REPORTS ====================

    loadReports() {
        const year = this.currentMonth.getFullYear();
        const month = this.currentMonth.getMonth() + 1;

        this.updateCategoryBreakdown(year, month);
        this.updateSavingsAnalysis(year, month);
    }

    updateCategoryBreakdown(year, month) {
        const breakdown = this.getExpenseBreakdown(year, month);
        
        const tbody = document.getElementById('categoryTableBody');
        const categories = Object.keys(breakdown);
        const total = Object.values(breakdown).reduce((a, b) => a + b, 0);

        if (categories.length === 0) {
            tbody.innerHTML = '<tr><td colspan="3" class="text-center">No expense data</td></tr>';
            return;
        }

        tbody.innerHTML = categories.map(category => {
            const amount = breakdown[category];
            const percentage = total > 0 ? ((amount / total) * 100).toFixed(2) : 0;
            
            return `
                <tr>
                    <td>${category}</td>
                    <td>${this.formatCurrency(amount)}</td>
                    <td>${percentage}%</td>
                </tr>
            `;
        }).join('');
    }

    updateSavingsAnalysis(year, month) {
        const income = this.getMonthlyIncome(year, month);
        const expenses = this.getMonthlyExpenses(year, month);
        const savings = income - expenses;

        document.getElementById('monthSavings').textContent = this.formatCurrency(savings);
        // In a real app, would calculate average from historical data
        document.getElementById('avgSavings').textContent = this.formatCurrency(savings);
        document.getElementById('savingsTrend').textContent = savings > 0 ? '📈 Positive' : '📉 Negative';
    }

    // ==================== MOCK DATA OPERATIONS ====================
    // In production, these would call REST API endpoints

    getMonthlyIncome(year, month) {
        return this.incomes
            .filter(i => {
                const d = new Date(i.date);
                return d.getFullYear() === year && d.getMonth() + 1 === month;
            })
            .reduce((sum, i) => sum + i.amount, 0);
    }

    getMonthlyExpenses(year, month) {
        return this.expenses
            .filter(e => {
                const d = new Date(e.date);
                return d.getFullYear() === year && d.getMonth() + 1 === month;
            })
            .reduce((sum, e) => sum + e.amount, 0);
    }

    getIncomeList(year, month) {
        return this.incomes.filter(i => {
            const d = new Date(i.date);
            return d.getFullYear() === year && d.getMonth() + 1 === month;
        });
    }

    getExpenseList(year, month) {
        return this.expenses.filter(e => {
            const d = new Date(e.date);
            return d.getFullYear() === year && d.getMonth() + 1 === month;
        });
    }

    getAllTransactions(year, month) {
        const incomeTransactions = this.getIncomeList(year, month).map(i => ({
            type: 'income',
            amount: i.amount,
            category: i.category,
            description: i.source,
            date: i.date
        }));

        const expenseTransactions = this.getExpenseList(year, month).map(e => ({
            type: 'expense',
            amount: e.amount,
            category: e.category,
            description: e.description,
            date: e.date
        }));

        return [...incomeTransactions, ...expenseTransactions];
    }

    getExpenseBreakdown(year, month) {
        const breakdown = {};
        this.getExpenseList(year, month).forEach(expense => {
            breakdown[expense.category] = (breakdown[expense.category] || 0) + expense.amount;
        });
        return breakdown;
    }

    getCategorySpent(category, year = this.currentMonth.getFullYear(), month = this.currentMonth.getMonth() + 1) {
        return this.expenses
            .filter(e => {
                const d = new Date(e.date);
                return e.category === category && 
                    d.getFullYear() === year && 
                    d.getMonth() + 1 === month;
            })
            .reduce((sum, e) => sum + e.amount, 0);
    }

    getBudgetStatus(year, month) {
        // Mock data - in production, get from backend
        const spent = this.getMonthlyExpenses(year, month);
        const limit = 150000; // Default budget
        return {
            limit: limit,
            spent: spent,
            remaining: limit - spent
        };
    }

    // ==================== BACKEND API CALLS ====================
    // These are placeholder functions - in production, would make actual HTTP requests

    addIncomeTransaction(income) {
        // In production: POST /api/income
        this.incomes.push({
            ...income,
            id: Date.now()
        });
        return true;
    }

    addExpenseTransaction(expense) {
        // In production: POST /api/expense
        this.expenses.push({
            ...expense,
            id: Date.now()
        });
        return true;
    }

    setMonthlyBudget(budget) {
        // In production: POST /api/budget
        return true;
    }

    setCategoryLimit(category, limit) {
        // In production: POST /api/category-limit
        this.categoryLimits[category] = limit;
        return true;
    }

    // ==================== UTILITY FUNCTIONS ====================

    formatCurrency(value) {
        return new Intl.NumberFormat('en-IN', {
            style: 'currency',
            currency: 'INR',
            minimumFractionDigits: 2,
            maximumFractionDigits: 2
        }).format(value);
    }

    showMessage(message, type, elementId) {
        const element = document.getElementById(elementId);
        element.textContent = message;
        element.className = `message-box show ${type}`;
        
        setTimeout(() => {
            element.classList.remove('show');
        }, 3000);
    }

    updateDashboard() {
        this.updateSummaryCards();
        this.updateBudgetStatus();
        this.loadRecentTransactions();
    }
}

// ============================================================================
// Initialize Application
// ============================================================================

document.addEventListener('DOMContentLoaded', () => {
    new FinanceTrackerApp();
});
