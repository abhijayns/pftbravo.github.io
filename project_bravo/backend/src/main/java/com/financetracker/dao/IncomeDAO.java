package com.financetracker.dao;

import com.financetracker.database.DatabaseConnection;
import com.financetracker.model.Income;
import java.sql.*;
import java.util.ArrayList;
import java.util.List;

/**
 * IncomeDAO - Data Access Object for Income operations
 */
public class IncomeDAO {
    
    private DatabaseConnection dbConnection;
    
    public IncomeDAO() {
        this.dbConnection = DatabaseConnection.getInstance();
    }
    
    /**
     * Add a new income entry
     */
    public boolean addIncome(Income income, StringBuilder errorMessage) {
        String sql = "{ CALL sp_add_income(?, ?, ?, ?, ?, ?, ?, ?) }";
        
        try (Connection conn = dbConnection.getConnection();
             CallableStatement cstmt = conn.prepareCall(sql)) {
            
            cstmt.setInt(1, income.getUserId());
            cstmt.setDouble(2, income.getIncomeAmount());
            cstmt.setString(3, income.getIncomeSource());
            cstmt.setString(4, income.getIncomeCategory());
            cstmt.setDate(5, new java.sql.Date(income.getIncomeDate().getTime()));
            cstmt.setString(6, income.getDescription());
            
            cstmt.registerOutParameter(7, Types.VARCHAR); // status
            cstmt.registerOutParameter(8, Types.VARCHAR); // message
            
            cstmt.execute();
            
            String status = cstmt.getString(7);
            String message = cstmt.getString(8);
            errorMessage.append(message);
            
            return "SUCCESS".equals(status);
            
        } catch (SQLException e) {
            errorMessage.append("Database error: ").append(e.getMessage());
            e.printStackTrace();
            return false;
        }
    }
    
    /**
     * Get income by ID
     */
    public Income getIncomeById(int incomeId) {
        String sql = "SELECT * FROM income_logs WHERE income_id = ?";
        
        try (Connection conn = dbConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, incomeId);
            ResultSet rs = pstmt.executeQuery();
            
            if (rs.next()) {
                return mapResultSetToIncome(rs);
            }
            
        } catch (SQLException e) {
            e.printStackTrace();
        }
        
        return null;
    }
    
    /**
     * Get all income for a user in a specific month
     */
    public List<Income> getIncomeByUserAndMonth(int userId, int year, int month) {
        List<Income> incomeList = new ArrayList<>();
        String sql = "SELECT * FROM income_logs " +
                    "WHERE user_id = ? AND EXTRACT(YEAR FROM income_date) = ? " +
                    "AND EXTRACT(MONTH FROM income_date) = ? " +
                    "ORDER BY income_date DESC";
        
        try (Connection conn = dbConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, userId);
            pstmt.setInt(2, year);
            pstmt.setInt(3, month);
            
            ResultSet rs = pstmt.executeQuery();
            
            while (rs.next()) {
                incomeList.add(mapResultSetToIncome(rs));
            }
            
        } catch (SQLException e) {
            e.printStackTrace();
        }
        
        return incomeList;
    }
    
    /**
     * Get monthly total income for a user
     */
    public double getMonthlyIncomeTotal(int userId, int year, int month) {
        String sql = "SELECT SUM(income_amount) as total FROM income_logs " +
                    "WHERE user_id = ? AND EXTRACT(YEAR FROM income_date) = ? " +
                    "AND EXTRACT(MONTH FROM income_date) = ?";
        
        try (Connection conn = dbConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, userId);
            pstmt.setInt(2, year);
            pstmt.setInt(3, month);
            
            ResultSet rs = pstmt.executeQuery();
            
            if (rs.next()) {
                return rs.getDouble("total");
            }
            
        } catch (SQLException e) {
            e.printStackTrace();
        }
        
        return 0;
    }
    
    /**
     * Get income by category for a user and month
     */
    public List<Income> getIncomeByCategory(int userId, String category, int year, int month) {
        List<Income> incomeList = new ArrayList<>();
        String sql = "SELECT * FROM income_logs " +
                    "WHERE user_id = ? AND income_category = ? " +
                    "AND EXTRACT(YEAR FROM income_date) = ? " +
                    "AND EXTRACT(MONTH FROM income_date) = ? " +
                    "ORDER BY income_date DESC";
        
        try (Connection conn = dbConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, userId);
            pstmt.setString(2, category);
            pstmt.setInt(3, year);
            pstmt.setInt(4, month);
            
            ResultSet rs = pstmt.executeQuery();
            
            while (rs.next()) {
                incomeList.add(mapResultSetToIncome(rs));
            }
            
        } catch (SQLException e) {
            e.printStackTrace();
        }
        
        return incomeList;
    }
    
    /**
     * Update income entry
     */
    public boolean updateIncome(Income income) {
        String sql = "UPDATE income_logs SET income_amount = ?, income_source = ?, " +
                    "income_category = ?, description = ? " +
                    "WHERE income_id = ? AND user_id = ?";
        
        try (Connection conn = dbConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setDouble(1, income.getIncomeAmount());
            pstmt.setString(2, income.getIncomeSource());
            pstmt.setString(3, income.getIncomeCategory());
            pstmt.setString(4, income.getDescription());
            pstmt.setInt(5, income.getIncomeId());
            pstmt.setInt(6, income.getUserId());
            
            int rowsAffected = pstmt.executeUpdate();
            conn.commit();
            
            return rowsAffected > 0;
            
        } catch (SQLException e) {
            e.printStackTrace();
        }
        
        return false;
    }
    
    /**
     * Delete income entry
     */
    public boolean deleteIncome(int incomeId, int userId) {
        String sql = "DELETE FROM income_logs WHERE income_id = ? AND user_id = ?";
        
        try (Connection conn = dbConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, incomeId);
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
     * Map ResultSet to Income object
     */
    private Income mapResultSetToIncome(ResultSet rs) throws SQLException {
        Income income = new Income();
        income.setIncomeId(rs.getInt("income_id"));
        income.setUserId(rs.getInt("user_id"));
        income.setIncomeAmount(rs.getDouble("income_amount"));
        income.setIncomeSource(rs.getString("income_source"));
        income.setIncomeCategory(rs.getString("income_category"));
        income.setIncomeDate(new java.util.Date(rs.getDate("income_date").getTime()));
        income.setDescription(rs.getString("description"));
        income.setCreatedDate(new java.util.Date(rs.getDate("created_date").getTime()));
        return income;
    }
}
