package com.financetracker.model;

import java.util.Date;

/**
 * Expense - Represents an expense transaction
 */
public class Expense {
    private int expenseId;
    private int userId;
    private double expenseAmount;
    private String expenseCategory;
    private Date expenseDate;
    private String description;
    private String paymentMethod;
    private Date createdDate;
    private String budgetEnforced;
    
    // Valid categories
    public static final String[] VALID_CATEGORIES = {
        "FOOD", "TRANSPORT", "UTILITIES", "ENTERTAINMENT", "HEALTHCARE",
        "EDUCATION", "SHOPPING", "SUBSCRIPTIONS", "INSURANCE", "OTHER"
    };
    
    // Valid payment methods
    public static final String[] VALID_PAYMENT_METHODS = {
        "CASH", "CREDIT_CARD", "DEBIT_CARD", "NET_BANKING", "UPI"
    };
    
    public Expense() {}
    
    public Expense(int userId, double expenseAmount, String expenseCategory,
                   Date expenseDate, String paymentMethod) {
        this.userId = userId;
        this.expenseAmount = expenseAmount;
        this.expenseCategory = expenseCategory;
        this.expenseDate = expenseDate;
        this.paymentMethod = paymentMethod;
        this.budgetEnforced = "N";
    }
    
    // Getters and Setters
    public int getExpenseId() { return expenseId; }
    public void setExpenseId(int expenseId) { this.expenseId = expenseId; }
    
    public int getUserId() { return userId; }
    public void setUserId(int userId) { this.userId = userId; }
    
    public double getExpenseAmount() { return expenseAmount; }
    public void setExpenseAmount(double expenseAmount) { this.expenseAmount = expenseAmount; }
    
    public String getExpenseCategory() { return expenseCategory; }
    public void setExpenseCategory(String expenseCategory) { this.expenseCategory = expenseCategory; }
    
    public Date getExpenseDate() { return expenseDate; }
    public void setExpenseDate(Date expenseDate) { this.expenseDate = expenseDate; }
    
    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }
    
    public String getPaymentMethod() { return paymentMethod; }
    public void setPaymentMethod(String paymentMethod) { this.paymentMethod = paymentMethod; }
    
    public Date getCreatedDate() { return createdDate; }
    public void setCreatedDate(Date createdDate) { this.createdDate = createdDate; }
    
    public String getBudgetEnforced() { return budgetEnforced; }
    public void setBudgetEnforced(String budgetEnforced) { this.budgetEnforced = budgetEnforced; }
    
    @Override
    public String toString() {
        return "Expense{" +
                "expenseId=" + expenseId +
                ", userId=" + userId +
                ", amount=" + expenseAmount +
                ", category='" + expenseCategory + '\'' +
                ", date=" + expenseDate +
                ", paymentMethod='" + paymentMethod + '\'' +
                '}';
    }
}
