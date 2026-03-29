package com.financetracker.dao;

import com.financetracker.database.DatabaseConnection;
import com.financetracker.model.Budget;
import java.sql.*;
import java.util.ArrayList;
import java.util.List;

/**
 * BudgetDAO - Data Access Object for Budget operations
 */
public class BudgetDAO {
    
    private DatabaseConnection dbConnection;
    
    public BudgetDAO() {
        this.dbConnection = DatabaseConnection.getInstance();
    }
    
    /**
     * Set or update monthly budget
     */
    public boolean setMonthlyBudget(Budget budget, StringBuilder errorMessage) {
        String sql = "{ CALL sp_set_monthly_budget(?, ?, ?, ?, ?, ?) }";
        
        try (Connection conn = dbConnection.getConnection();
             CallableStatement cstmt = conn.prepareCall(sql)) {
            
            cstmt.setInt(1, budget.getUserId());
            cstmt.setDate(2, new java.sql.Date(budget.getBudgetMonth().getTime()));
            cstmt.setDouble(3, budget.getMonthlyLimit());
            cstmt.setInt(4, budget.getAlertThreshold());
            
            cstmt.registerOutParameter(5, Types.VARCHAR); // status
            cstmt.registerOutParameter(6, Types.VARCHAR); // message
            
            cstmt.execute();
            
            String status = cstmt.getString(5);
            String message = cstmt.getString(6);
            errorMessage.append(message);
            
            return "SUCCESS".equals(status);
            
        } catch (SQLException e) {
            errorMessage.append("Database error: ").append(e.getMessage());
            e.printStackTrace();
            return false;
        }
    }
    
    /**
     * Get budget for a user and month
     */
    public Budget getBudgetByUserAndMonth(int userId, int year, int month) {
        String sql = "SELECT * FROM monthly_budgets " +
                    "WHERE user_id = ? AND EXTRACT(YEAR FROM budget_month) = ? " +
                    "AND EXTRACT(MONTH FROM budget_month) = ?";
        
        try (Connection conn = dbConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, userId);
            pstmt.setInt(2, year);
            pstmt.setInt(3, month);
            
            ResultSet rs = pstmt.executeQuery();
            
            if (rs.next()) {
                return mapResultSetToBudget(rs);
            }
            
        } catch (SQLException e) {
            e.printStackTrace();
        }
        
        return null;
    }
    
    /**
     * Get all budgets for a user
     */
    public List<Budget> getBudgetsByUser(int userId) {
        List<Budget> budgets = new ArrayList<>();
        String sql = "SELECT * FROM monthly_budgets WHERE user_id = ? ORDER BY budget_month DESC";
        
        try (Connection conn = dbConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, userId);
            ResultSet rs = pstmt.executeQuery();
            
            while (rs.next()) {
                budgets.add(mapResultSetToBudget(rs));
            }
            
        } catch (SQLException e) {
            e.printStackTrace();
        }
        
        return budgets;
    }
    
    /**
     * Update budget
     */
    public boolean updateBudget(Budget budget) {
        String sql = "UPDATE monthly_budgets SET monthly_limit = ?, alert_threshold = ?, " +
                    "last_modified_date = SYSDATE WHERE budget_id = ? AND user_id = ?";
        
        try (Connection conn = dbConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setDouble(1, budget.getMonthlyLimit());
            pstmt.setInt(2, budget.getAlertThreshold());
            pstmt.setInt(3, budget.getBudgetId());
            pstmt.setInt(4, budget.getUserId());
            
            int rowsAffected = pstmt.executeUpdate();
            conn.commit();
            
            return rowsAffected > 0;
            
        } catch (SQLException e) {
            e.printStackTrace();
        }
        
        return false;
    }
    
    /**
     * Delete budget
     */
    public boolean deleteBudget(int budgetId, int userId) {
        String sql = "DELETE FROM monthly_budgets WHERE budget_id = ? AND user_id = ?";
        
        try (Connection conn = dbConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, budgetId);
            pstmt.setInt(2, userId);
            
            int rowsAffected = pstmt.executeUpdate();
            conn.commit();
            
            return rowsAffected > 0;
            
        } catch (SQLException e) {
            e.printStackTrace();
        }
        
        return false;
    }
    
    /**
     * Set category-specific budget limit
     */
    public boolean setCategoryLimit(int userId, String category, double limit, 
                                   int alertThreshold, StringBuilder errorMessage) {
        String sql = "{ CALL sp_set_category_limit(?, ?, ?, ?, ?, ?) }";
        
        try (Connection conn = dbConnection.getConnection();
             CallableStatement cstmt = conn.prepareCall(sql)) {
            
            cstmt.setInt(1, userId);
            cstmt.setString(2, category);
            cstmt.setDouble(3, limit);
            cstmt.setInt(4, alertThreshold);
            
            cstmt.registerOutParameter(5, Types.VARCHAR); // status
            cstmt.registerOutParameter(6, Types.VARCHAR); // message
            
            cstmt.execute();
            
            String status = cstmt.getString(5);
            String message = cstmt.getString(6);
            errorMessage.append(message);
            
            return "SUCCESS".equals(status);
            
        } catch (SQLException e) {
            errorMessage.append("Database error: ").append(e.getMessage());
            e.printStackTrace();
            return false;
        }
    }
    
    /**
     * Get category budget limit
     */
    public double getCategoryLimit(int userId, String category) {
        String sql = "SELECT category_limit FROM category_budget_limits " +
                    "WHERE user_id = ? AND expense_category = ?";
        
        try (Connection conn = dbConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, userId);
            pstmt.setString(2, category);
            
            ResultSet rs = pstmt.executeQuery();
            
            if (rs.next()) {
                return rs.getDouble("category_limit");
            }
            
        } catch (SQLException e) {
            e.printStackTrace();
        }
        
        return -1; // No limit found
    }
    
    /**
     * Map ResultSet to Budget object
     */
    private Budget mapResultSetToBudget(ResultSet rs) throws SQLException {
        Budget budget = new Budget();
        budget.setBudgetId(rs.getInt("budget_id"));
        budget.setUserId(rs.getInt("user_id"));
        budget.setBudgetMonth(new java.util.Date(rs.getDate("budget_month").getTime()));
        budget.setMonthlyLimit(rs.getDouble("monthly_limit"));
        budget.setAlertThreshold(rs.getInt("alert_threshold"));
        budget.setCreatedDate(new java.util.Date(rs.getDate("created_date").getTime()));
        
        java.sql.Date modDate = rs.getDate("last_modified_date");
        if (modDate != null) {
            budget.setLastModifiedDate(new java.util.Date(modDate.getTime()));
        }
        
        return budget;
    }
}
