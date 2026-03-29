package com.financetracker.model;

import java.util.Date;

/**
 * Budget - Represents a monthly budget for a user
 */
public class Budget {
    private int budgetId;
    private int userId;
    private Date budgetMonth;
    private double monthlyLimit;
    private int alertThreshold;
    private Date createdDate;
    private Date lastModifiedDate;
    
    public Budget() {}
    
    public Budget(int userId, Date budgetMonth, double monthlyLimit) {
        this.userId = userId;
        this.budgetMonth = budgetMonth;
        this.monthlyLimit = monthlyLimit;
        this.alertThreshold = 80;
    }
    
    // Getters and Setters
    public int getBudgetId() { return budgetId; }
    public void setBudgetId(int budgetId) { this.budgetId = budgetId; }
    
    public int getUserId() { return userId; }
    public void setUserId(int userId) { this.userId = userId; }
    
    public Date getBudgetMonth() { return budgetMonth; }
    public void setBudgetMonth(Date budgetMonth) { this.budgetMonth = budgetMonth; }
    
    public double getMonthlyLimit() { return monthlyLimit; }
    public void setMonthlyLimit(double monthlyLimit) { this.monthlyLimit = monthlyLimit; }
    
    public int getAlertThreshold() { return alertThreshold; }
    public void setAlertThreshold(int alertThreshold) { this.alertThreshold = alertThreshold; }
    
    public Date getCreatedDate() { return createdDate; }
    public void setCreatedDate(Date createdDate) { this.createdDate = createdDate; }
    
    public Date getLastModifiedDate() { return lastModifiedDate; }
    public void setLastModifiedDate(Date lastModifiedDate) { this.lastModifiedDate = lastModifiedDate; }
    
    @Override
    public String toString() {
        return "Budget{" +
                "budgetId=" + budgetId +
                ", userId=" + userId +
                ", month=" + budgetMonth +
                ", limit=" + monthlyLimit +
                ", threshold=" + alertThreshold + "%" +
                '}';
    }
}
