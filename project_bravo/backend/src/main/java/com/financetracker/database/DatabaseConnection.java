package com.financetracker.database;

import java.sql.Connection;
import java.sql.SQLException;
import java.sql.DriverManager;

/**
 * DatabaseConnection - Manages Oracle Database connections
 * Provides singleton pattern for connection pooling and management
 */
public class DatabaseConnection {
    
    // Oracle Database configuration
    private static final String DB_URL = "jdbc:oracle:thin:@localhost:1521:XE";
    private static final String DB_USER = "financetracker";
    private static final String DB_PASSWORD = "finance123"; // Change in production
    private static final String DB_DRIVER = "oracle.jdbc.OracleDriver";
    
    // Connection management
    private static DatabaseConnection instance;
    
    static {
        try {
            Class.forName(DB_DRIVER);
        } catch (ClassNotFoundException e) {
            System.err.println("Oracle JDBC Driver not found!");
            e.printStackTrace();
        }
    }
    
    /**
     * Private constructor for singleton pattern
     */
    private DatabaseConnection() {
    }
    
    /**
     * Singleton pattern - get instance
     */
    public static DatabaseConnection getInstance() {
        if (instance == null) {
            synchronized (DatabaseConnection.class) {
                if (instance == null) {
                    instance = new DatabaseConnection();
                }
            }
        }
        return instance;
    }
    
    /**
     * Get a new connection to the database
     * In production, would use HikariCP for connection pooling
     */
    public Connection getConnection() throws SQLException {
        try {
            return DriverManager.getConnection(DB_URL, DB_USER, DB_PASSWORD);
        } catch (SQLException e) {
            System.err.println("Failed to establish database connection: " + e.getMessage());
            throw new SQLException("Database connection failed", e);
        }
    }
    
    /**
     * Test the database connection
     */
    public static boolean testConnection() {
        try {
            Connection conn = getInstance().getConnection();
            if (conn != null && !conn.isClosed()) {
                System.out.println("Database connection successful!");
                conn.close();
                return true;
            }
        } catch (SQLException e) {
            System.err.println("Database connection test failed: " + e.getMessage());
        }
        return false;
    }
}
