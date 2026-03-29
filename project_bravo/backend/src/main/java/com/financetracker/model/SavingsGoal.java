package com.financetracker.model;

import java.util.Date;

/**
 * SavingsGoal - Represents a savings goal for a user
 */
public class SavingsGoal {
    private int goalId;
    private int userId;
    private String goalName;
    private double goalAmount;
    private double currentSavings;
    private Date targetDate;
    private String goalStatus;
    private String goalCategory;
    private int priority;
    private Date createdDate;
    private Date lastModifiedDate;
    
    // Status constants
    public static final String STATUS_ACTIVE = "ACTIVE";
    public static final String STATUS_COMPLETED = "COMPLETED";
    public static final String STATUS_ABANDONED = "ABANDONED";
    
    public SavingsGoal() {}
    
    public SavingsGoal(int userId, String goalName, double goalAmount,
                       Date targetDate, int priority) {
        this.userId = userId;
        this.goalName = goalName;
        this.goalAmount = goalAmount;
        this.currentSavings = 0;
        this.targetDate = targetDate;
        this.priority = priority;
        this.goalStatus = STATUS_ACTIVE;
    }
    
    // Getters and Setters
    public int getGoalId() { return goalId; }
    public void setGoalId(int goalId) { this.goalId = goalId; }
    
    public int getUserId() { return userId; }
    public void setUserId(int userId) { this.userId = userId; }
    
    public String getGoalName() { return goalName; }
    public void setGoalName(String goalName) { this.goalName = goalName; }
    
    public double getGoalAmount() { return goalAmount; }
    public void setGoalAmount(double goalAmount) { this.goalAmount = goalAmount; }
    
    public double getCurrentSavings() { return currentSavings; }
    public void setCurrentSavings(double currentSavings) { this.currentSavings = currentSavings; }
    
    public Date getTargetDate() { return targetDate; }
    public void setTargetDate(Date targetDate) { this.targetDate = targetDate; }
    
    public String getGoalStatus() { return goalStatus; }
    public void setGoalStatus(String goalStatus) { this.goalStatus = goalStatus; }
    
    public String getGoalCategory() { return goalCategory; }
    public void setGoalCategory(String goalCategory) { this.goalCategory = goalCategory; }
    
    public int getPriority() { return priority; }
    public void setPriority(int priority) { this.priority = priority; }
    
    public Date getCreatedDate() { return createdDate; }
    public void setCreatedDate(Date createdDate) { this.createdDate = createdDate; }
    
    public Date getLastModifiedDate() { return lastModifiedDate; }
    public void setLastModifiedDate(Date lastModifiedDate) { this.lastModifiedDate = lastModifiedDate; }
    
    public double getProgressPercentage() {
        if (goalAmount == 0) return 0;
        return (currentSavings / goalAmount) * 100;
    }
    
    @Override
    public String toString() {
        return "SavingsGoal{" +
                "goalId=" + goalId +
                ", userId=" + userId +
                ", goalName='" + goalName + '\'' +
                ", goalAmount=" + goalAmount +
                ", currentSavings=" + currentSavings +
                ", progress=" + String.format("%.2f", getProgressPercentage()) + "%" +
                ", targetDate=" + targetDate +
                ", status='" + goalStatus + '\'' +
                ", priority=" + priority +
                '}';
    }
}

/**
 * CategoryBudgetLimit - Represents category-specific budget limits
 */
class CategoryBudgetLimit {
    private int categoryLimitId;
    private int userId;
    private String expenseCategory;
    private double categoryLimit;
    private int alertThreshold;
    private Date createdDate;
    private Date lastModifiedDate;
    
    public CategoryBudgetLimit() {}
    
    public CategoryBudgetLimit(int userId, String expenseCategory, double categoryLimit) {
        this.userId = userId;
        this.expenseCategory = expenseCategory;
        this.categoryLimit = categoryLimit;
        this.alertThreshold = 75;
    }
    
    // Getters and Setters
    public int getCategoryLimitId() { return categoryLimitId; }
    public void setCategoryLimitId(int categoryLimitId) { this.categoryLimitId = categoryLimitId; }
    
    public int getUserId() { return userId; }
    public void setUserId(int userId) { this.userId = userId; }
    
    public String getExpenseCategory() { return expenseCategory; }
    public void setExpenseCategory(String expenseCategory) { this.expenseCategory = expenseCategory; }
    
    public double getCategoryLimit() { return categoryLimit; }
    public void setCategoryLimit(double categoryLimit) { this.categoryLimit = categoryLimit; }
    
    public int getAlertThreshold() { return alertThreshold; }
    public void setAlertThreshold(int alertThreshold) { this.alertThreshold = alertThreshold; }
    
    public Date getCreatedDate() { return createdDate; }
    public void setCreatedDate(Date createdDate) { this.createdDate = createdDate; }
    
    public Date getLastModifiedDate() { return lastModifiedDate; }
    public void setLastModifiedDate(Date lastModifiedDate) { this.lastModifiedDate = lastModifiedDate; }
}
