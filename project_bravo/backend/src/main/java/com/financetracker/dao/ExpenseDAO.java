package com.financetracker.dao;

import com.financetracker.database.DatabaseConnection;
import com.financetracker.model.Expense;
import java.sql.*;
import java.util.ArrayList;
import java.util.List;

/**
 * ExpenseDAO - Data Access Object for Expense operations
 * Handles all database operations related to expenses
 */
public class ExpenseDAO {
    
    private DatabaseConnection dbConnection;
    
    public ExpenseDAO() {
        this.dbConnection = DatabaseConnection.getInstance();
    }
    
    /**
     * Add a new expense entry
     * Calls the stored procedure sp_add_expense for validation and insertion
     */
    public boolean addExpense(Expense expense, StringBuilder errorMessage) {
        String sql = "{ CALL sp_add_expense(?, ?, ?, ?, ?, ?, ?, ?, ?) }";
        
        try (Connection conn = dbConnection.getConnection();
             CallableStatement cstmt = conn.prepareCall(sql)) {
            
            // Set input parameters
            cstmt.setInt(1, expense.getUserId());
            cstmt.setDouble(2, expense.getExpenseAmount());
            cstmt.setString(3, expense.getExpenseCategory());
            cstmt.setDate(4, new java.sql.Date(expense.getExpenseDate().getTime()));
            cstmt.setString(5, expense.getDescription());
            cstmt.setString(6, expense.getPaymentMethod());
            
            // Set output parameters
            cstmt.registerOutParameter(7, Types.VARCHAR); // status
            cstmt.registerOutParameter(8, Types.VARCHAR); // message
            cstmt.registerOutParameter(9, Types.INTEGER); // expense_id
            
            // Execute procedure
            cstmt.execute();
            
            // Get results
            String status = cstmt.getString(7);
            String message = cstmt.getString(8);
            int expenseId = cstmt.getInt(9);
            
            errorMessage.append(message);
            
            if ("SUCCESS".equals(status)) {
                expense.setExpenseId(expenseId);
                return true;
            }
            
            return false;
            
        } catch (SQLException e) {
            errorMessage.append("Database error: ").append(e.getMessage());
            e.printStackTrace();
            return false;
        }
    }
    
    /**
     * Get expense by ID
     */
    public Expense getExpenseById(int expenseId) {
        String sql = "SELECT * FROM expense_logs WHERE expense_id = ?";
        
        try (Connection conn = dbConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, expenseId);
            ResultSet rs = pstmt.executeQuery();
            
            if (rs.next()) {
                return mapResultSetToExpense(rs);
            }
            
        } catch (SQLException e) {
            e.printStackTrace();
        }
        
        return null;
    }
    
    /**
     * Get all expenses for a user in a specific month
     */
    public List<Expense> getExpensesByUserAndMonth(int userId, int year, int month) {
        List<Expense> expenses = new ArrayList<>();
        String sql = "SELECT * FROM expense_logs " +
                    "WHERE user_id = ? AND EXTRACT(YEAR FROM expense_date) = ? " +
                    "AND EXTRACT(MONTH FROM expense_date) = ? " +
                    "ORDER BY expense_date DESC";
        
        try (Connection conn = dbConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, userId);
            pstmt.setInt(2, year);
            pstmt.setInt(3, month);
            
            ResultSet rs = pstmt.executeQuery();
            
            while (rs.next()) {
                expenses.add(mapResultSetToExpense(rs));
            }
            
        } catch (SQLException e) {
            e.printStackTrace();
        }
        
        return expenses;
    }
    
    /**
     * Get expenses by category for a user and month
     */
    public List<Expense> getExpensesByCategory(int userId, String category, int year, int month) {
        List<Expense> expenses = new ArrayList<>();
        String sql = "SELECT * FROM expense_logs " +
                    "WHERE user_id = ? AND expense_category = ? " +
                    "AND EXTRACT(YEAR FROM expense_date) = ? " +
                    "AND EXTRACT(MONTH FROM expense_date) = ? " +
                    "ORDER BY expense_date DESC";
        
        try (Connection conn = dbConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, userId);
            pstmt.setString(2, category);
            pstmt.setInt(3, year);
            pstmt.setInt(4, month);
            
            ResultSet rs = pstmt.executeQuery();
            
            while (rs.next()) {
                expenses.add(mapResultSetToExpense(rs));
            }
            
        } catch (SQLException e) {
            e.printStackTrace();
        }
        
        return expenses;
    }
    
    /**
     * Update an expense entry
     */
    public boolean updateExpense(Expense expense) {
        String sql = "UPDATE expense_logs SET expense_amount = ?, description = ?, " +
                    "payment_method = ? WHERE expense_id = ? AND user_id = ?";
        
        try (Connection conn = dbConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setDouble(1, expense.getExpenseAmount());
            pstmt.setString(2, expense.getDescription());
            pstmt.setString(3, expense.getPaymentMethod());
            pstmt.setInt(4, expense.getExpenseId());
            pstmt.setInt(5, expense.getUserId());
            
            int rowsAffected = pstmt.executeUpdate();
            conn.commit();
            
            return rowsAffected > 0;
            
        } catch (SQLException e) {
            e.printStackTrace();
        }
        
        return false;
    }
    
    /**
     * Delete an expense entry
     */
    public boolean deleteExpense(int expenseId, int userId) {
        String sql = "DELETE FROM expense_logs WHERE expense_id = ? AND user_id = ?";
        
        try (Connection conn = dbConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, expenseId);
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
     * Get monthly total expenses for a user
     */
    public double getMonthlyExpenseTotal(int userId, int year, int month) {
        String sql = "SELECT SUM(expense_amount) as total FROM expense_logs " +
                    "WHERE user_id = ? AND EXTRACT(YEAR FROM expense_date) = ? " +
                    "AND EXTRACT(MONTH FROM expense_date) = ?";
        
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
     * Get category total expenses for a user in a month
     */
    public double getCategoryExpenseTotal(int userId, String category, int year, int month) {
        String sql = "SELECT SUM(expense_amount) as total FROM expense_logs " +
                    "WHERE user_id = ? AND expense_category = ? " +
                    "AND EXTRACT(YEAR FROM expense_date) = ? " +
                    "AND EXTRACT(MONTH FROM expense_date) = ?";
        
        try (Connection conn = dbConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, userId);
            pstmt.setString(2, category);
            pstmt.setInt(3, year);
            pstmt.setInt(4, month);
            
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
     * Map ResultSet to Expense object
     */
    private Expense mapResultSetToExpense(ResultSet rs) throws SQLException {
        Expense expense = new Expense();
        expense.setExpenseId(rs.getInt("expense_id"));
        expense.setUserId(rs.getInt("user_id"));
        expense.setExpenseAmount(rs.getDouble("expense_amount"));
        expense.setExpenseCategory(rs.getString("expense_category"));
        expense.setExpenseDate(new java.util.Date(rs.getDate("expense_date").getTime()));
        expense.setDescription(rs.getString("description"));
        expense.setPaymentMethod(rs.getString("payment_method"));
        expense.setCreatedDate(new java.util.Date(rs.getDate("created_date").getTime()));
        expense.setBudgetEnforced(rs.getString("budget_enforced"));
        return expense;
    }
}
