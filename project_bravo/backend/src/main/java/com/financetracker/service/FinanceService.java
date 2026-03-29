package com.financetracker.service;

import com.financetracker.dao.ExpenseDAO;
import com.financetracker.dao.IncomeDAO;
import com.financetracker.dao.BudgetDAO;
import com.financetracker.model.*;
import java.util.*;

/**
 * FinanceService - Business logic layer for financial operations
 * Acts as intermediary between DAOs and frontend
 */
public class FinanceService {
    
    private ExpenseDAO expenseDAO;
    private IncomeDAO incomeDAO;
    private BudgetDAO budgetDAO;
    
    public FinanceService() {
        this.expenseDAO = new ExpenseDAO();
        this.incomeDAO = new IncomeDAO();
        this.budgetDAO = new BudgetDAO();
    }
    
    // ==================== INCOME OPERATIONS ====================
    
    /**
     * Record a new income entry
     */
    public Map<String, Object> recordIncome(Income income) {
        Map<String, Object> result = new HashMap<>();
        StringBuilder errorMsg = new StringBuilder();
        
        try {
            // Validate income
            if (!validateIncome(income, errorMsg)) {
                result.put("success", false);
                result.put("message", errorMsg.toString());
                return result;
            }
            
            // Add income
            if (incomeDAO.addIncome(income, errorMsg)) {
                result.put("success", true);
                result.put("message", errorMsg.toString());
                result.put("incomeId", income.getIncomeId());
            } else {
                result.put("success", false);
                result.put("message", errorMsg.toString());
            }
        } catch (Exception e) {
            result.put("success", false);
            result.put("message", "Error recording income: " + e.getMessage());
        }
        
        return result;
    }
    
    /**
     * Get all income for a user in a month
     */
    public List<Income> getMonthlyIncome(int userId, int year, int month) {
        return incomeDAO.getIncomeByUserAndMonth(userId, year, month);
    }
    
    // ==================== EXPENSE OPERATIONS ====================
    
    /**
     * Record a new expense with budget validation
     */
    public Map<String, Object> recordExpense(Expense expense) {
        Map<String, Object> result = new HashMap<>();
        StringBuilder errorMsg = new StringBuilder();
        
        try {
            // Validate expense
            if (!validateExpense(expense, errorMsg)) {
                result.put("success", false);
                result.put("message", errorMsg.toString());
                return result;
            }
            
            // Add expense (with triggers enforcing budget)
            if (expenseDAO.addExpense(expense, errorMsg)) {
                result.put("success", true);
                result.put("message", "Expense recorded successfully");
                result.put("expenseId", expense.getExpenseId());
            } else {
                result.put("success", false);
                result.put("message", errorMsg.toString());
            }
        } catch (Exception e) {
            result.put("success", false);
            result.put("message", "Error recording expense: " + e.getMessage());
        }
        
        return result;
    }
    
    /**
     * Get all expenses for a user in a month
     */
    public List<Expense> getMonthlyExpenses(int userId, int year, int month) {
        return expenseDAO.getExpensesByUserAndMonth(userId, year, month);
    }
    
    /**
     * Get expenses by category
     */
    public List<Expense> getExpensesByCategory(int userId, String category, int year, int month) {
        return expenseDAO.getExpensesByCategory(userId, category, year, month);
    }
    
    // ==================== BUDGET OPERATIONS ====================
    
    /**
     * Set monthly budget for user
     */
    public Map<String, Object> setMonthlyBudget(int userId, Date month, double limit, int threshold) {
        Map<String, Object> result = new HashMap<>();
        StringBuilder errorMsg = new StringBuilder();
        
        try {
            if (limit <= 0) {
                result.put("success", false);
                result.put("message", "Budget limit must be positive");
                return result;
            }
            
            Budget budget = new Budget();
            budget.setUserId(userId);
            budget.setBudgetMonth(month);
            budget.setMonthlyLimit(limit);
            budget.setAlertThreshold(threshold);
            
            if (budgetDAO.setMonthlyBudget(budget, errorMsg)) {
                result.put("success", true);
                result.put("message", errorMsg.toString());
            } else {
                result.put("success", false);
                result.put("message", errorMsg.toString());
            }
        } catch (Exception e) {
            result.put("success", false);
            result.put("message", "Error setting budget: " + e.getMessage());
        }
        
        return result;
    }
    
    /**
     * Set category-specific budget limit
     */
    public Map<String, Object> setCategoryLimit(int userId, String category, double limit, int threshold) {
        Map<String, Object> result = new HashMap<>();
        StringBuilder errorMsg = new StringBuilder();
        
        try {
            if (limit <= 0) {
                result.put("success", false);
                result.put("message", "Category limit must be positive");
                return result;
            }
            
            if (budgetDAO.setCategoryLimit(userId, category, limit, threshold, errorMsg)) {
                result.put("success", true);
                result.put("message", errorMsg.toString());
            } else {
                result.put("success", false);
                result.put("message", errorMsg.toString());
            }
        } catch (Exception e) {
            result.put("success", false);
            result.put("message", "Error setting category limit: " + e.getMessage());
        }
        
        return result;
    }
    
    /**
     * Get current budget status for a month
     */
    public Map<String, Object> getBudgetStatus(int userId, int year, int month) {
        Map<String, Object> status = new HashMap<>();
        
        Budget budget = budgetDAO.getBudgetByUserAndMonth(userId, year, month);
        
        if (budget == null) {
            status.put("hasBudget", false);
            return status;
        }
        
        double totalExpenses = expenseDAO.getMonthlyExpenseTotal(userId, year, month);
        double remaining = budget.getMonthlyLimit() - totalExpenses;
        double percentageUsed = (totalExpenses / budget.getMonthlyLimit()) * 100;
        
        status.put("hasBudget", true);
        status.put("limit", budget.getMonthlyLimit());
        status.put("spent", totalExpenses);
        status.put("remaining", remaining);
        status.put("percentageUsed", percentageUsed);
        status.put("threshold", budget.getAlertThreshold());
        status.put("alert", percentageUsed >= budget.getAlertThreshold());
        
        return status;
    }
    
    /**
     * Get budget by category
     */
    public Map<String, Object> getCategoryBudgetStatus(int userId, String category, int year, int month) {
        Map<String, Object> status = new HashMap<>();
        
        double categoryLimit = budgetDAO.getCategoryLimit(userId, category);
        
        if (categoryLimit < 0) {
            status.put("hasLimit", false);
            return status;
        }
        
        double categorySpent = expenseDAO.getCategoryExpenseTotal(userId, category, year, month);
        double remaining = categoryLimit - categorySpent;
        double percentageUsed = (categorySpent / categoryLimit) * 100;
        
        status.put("hasLimit", true);
        status.put("category", category);
        status.put("limit", categoryLimit);
        status.put("spent", categorySpent);
        status.put("remaining", remaining);
        status.put("percentageUsed", percentageUsed);
        
        return status;
    }
    
    // ==================== FINANCIAL SUMMARY ====================
    
    /**
     * Get monthly financial summary
     */
    public Map<String, Object> getMonthlyFinancialSummary(int userId, int year, int month) {
        Map<String, Object> summary = new HashMap<>();
        
        double totalIncome = incomeDAO.getMonthlyIncomeTotal(userId, year, month);
        double totalExpenses = expenseDAO.getMonthlyExpenseTotal(userId, year, month);
        double netBalance = totalIncome - totalExpenses;
        double savingsRate = totalIncome > 0 ? (netBalance / totalIncome) * 100 : 0;
        
        summary.put("month", String.format("%04d-%02d", year, month));
        summary.put("totalIncome", totalIncome);
        summary.put("totalExpenses", totalExpenses);
        summary.put("netBalance", netBalance);
        summary.put("savingsRate", savingsRate);
        
        // Add budget information
        Map<String, Object> budgetStatus = getBudgetStatus(userId, year, month);
        summary.put("budget", budgetStatus);
        
        // Add expense breakdown by category
        Map<String, Double> categoryBreakdown = getExpenseBreakdownByCategory(userId, year, month);
        summary.put("expensesByCategory", categoryBreakdown);
        
        return summary;
    }
    
    /**
     * Get expense breakdown by category
     */
    public Map<String, Double> getExpenseBreakdownByCategory(int userId, int year, int month) {
        Map<String, Double> breakdown = new HashMap<>();
        
        for (String category : Expense.VALID_CATEGORIES) {
            double categoryTotal = expenseDAO.getCategoryExpenseTotal(userId, category, year, month);
            if (categoryTotal > 0) {
                breakdown.put(category, categoryTotal);
            }
        }
        
        return breakdown;
    }
    
    // ==================== VALIDATION METHODS ====================
    
    /**
     * Validate income entry
     */
    private boolean validateIncome(Income income, StringBuilder errorMsg) {
        if (income.getIncomeAmount() <= 0) {
            errorMsg.append("Income amount must be positive");
            return false;
        }
        
        if (income.getIncomeDate() == null || income.getIncomeDate().after(new Date())) {
            errorMsg.append("Income date cannot be in the future");
            return false;
        }
        
        // Validate category
        boolean validCategory = Arrays.asList(Income.VALID_CATEGORIES)
                .contains(income.getIncomeCategory());
        if (!validCategory) {
            errorMsg.append("Invalid income category: ").append(income.getIncomeCategory());
            return false;
        }
        
        return true;
    }
    
    /**
     * Validate expense entry
     */
    private boolean validateExpense(Expense expense, StringBuilder errorMsg) {
        if (expense.getExpenseAmount() <= 0) {
            errorMsg.append("Expense amount must be positive");
            return false;
        }
        
        if (expense.getExpenseDate() == null || expense.getExpenseDate().after(new Date())) {
            errorMsg.append("Expense date cannot be in the future");
            return false;
        }
        
        // Validate category
        boolean validCategory = Arrays.asList(Expense.VALID_CATEGORIES)
                .contains(expense.getExpenseCategory());
        if (!validCategory) {
            errorMsg.append("Invalid expense category: ").append(expense.getExpenseCategory());
            return false;
        }
        
        // Validate payment method
        boolean validMethod = Arrays.asList(Expense.VALID_PAYMENT_METHODS)
                .contains(expense.getPaymentMethod());
        if (!validMethod) {
            errorMsg.append("Invalid payment method: ").append(expense.getPaymentMethod());
            return false;
        }
        
        return true;
    }
    
    // ==================== HELPER METHODS ====================
    
    /**
     * Get current month as Calendar
     */
    public static Calendar getCurrentMonth() {
        return Calendar.getInstance();
    }
    
    /**
     * Get year from date
     */
    public static int getYear(Date date) {
        Calendar cal = Calendar.getInstance();
        cal.setTime(date);
        return cal.get(Calendar.YEAR);
    }
    
    /**
     * Get month from date
     */
    public static int getMonth(Date date) {
        Calendar cal = Calendar.getInstance();
        cal.setTime(date);
        return cal.get(Calendar.MONTH) + 1; // Calendar.MONTH is 0-indexed
    }
}
