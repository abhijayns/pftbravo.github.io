package com.financetracker.model;

import java.util.Date;

/**
 * Income - Represents an income transaction
 */
public class Income {
    private int incomeId;
    private int userId;
    private double incomeAmount;
    private String incomeSource;
    private String incomeCategory;
    private Date incomeDate;
    private String description;
    private Date createdDate;
    
    // Valid categories
    public static final String[] VALID_CATEGORIES = {
        "SALARY", "FREELANCE", "INVESTMENT", "BONUS", "GIFT", "BUSINESS", "OTHER"
    };
    
    public Income() {}
    
    public Income(int userId, double incomeAmount, String incomeSource,
                  String incomeCategory, Date incomeDate) {
        this.userId = userId;
        this.incomeAmount = incomeAmount;
        this.incomeSource = incomeSource;
        this.incomeCategory = incomeCategory;
        this.incomeDate = incomeDate;
    }
    
    // Getters and Setters
    public int getIncomeId() { return incomeId; }
    public void setIncomeId(int incomeId) { this.incomeId = incomeId; }
    
    public int getUserId() { return userId; }
    public void setUserId(int userId) { this.userId = userId; }
    
    public double getIncomeAmount() { return incomeAmount; }
    public void setIncomeAmount(double incomeAmount) { this.incomeAmount = incomeAmount; }
    
    public String getIncomeSource() { return incomeSource; }
    public void setIncomeSource(String incomeSource) { this.incomeSource = incomeSource; }
    
    public String getIncomeCategory() { return incomeCategory; }
    public void setIncomeCategory(String incomeCategory) { this.incomeCategory = incomeCategory; }
    
    public Date getIncomeDate() { return incomeDate; }
    public void setIncomeDate(Date incomeDate) { this.incomeDate = incomeDate; }
    
    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }
    
    public Date getCreatedDate() { return createdDate; }
    public void setCreatedDate(Date createdDate) { this.createdDate = createdDate; }
    
    @Override
    public String toString() {
        return "Income{" +
                "incomeId=" + incomeId +
                ", userId=" + userId +
                ", amount=" + incomeAmount +
                ", source='" + incomeSource + '\'' +
                ", category='" + incomeCategory + '\'' +
                ", date=" + incomeDate +
                '}';
    }
}
