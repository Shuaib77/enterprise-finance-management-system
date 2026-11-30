IF DB_ID('EnterpriseFinance') IS NULL CREATE DATABASE EnterpriseFinance;
GO
USE EnterpriseFinance;
GO
CREATE TABLE dbo.Department(DepartmentID int PRIMARY KEY, Name nvarchar(100) NOT NULL UNIQUE);
CREATE TABLE dbo.Employee(EmployeeID int PRIMARY KEY, DepartmentID int NOT NULL REFERENCES dbo.Department, Name nvarchar(100) NOT NULL);
CREATE TABLE dbo.Customer(CustomerID int PRIMARY KEY, Name nvarchar(100) NOT NULL);
CREATE TABLE dbo.FinancialTransaction(TransactionID bigint IDENTITY PRIMARY KEY, ExternalID nvarchar(50) NOT NULL UNIQUE, EmployeeID int NOT NULL REFERENCES dbo.Employee, CustomerID int NULL REFERENCES dbo.Customer, TransactionDate date NOT NULL, Kind varchar(7) NOT NULL CHECK(Kind IN ('Revenue','Expense')), Amount decimal(18,2) NOT NULL CHECK(Amount>0));
CREATE INDEX IX_Finance_Date ON dbo.FinancialTransaction(TransactionDate,Kind) INCLUDE(Amount,EmployeeID);
CREATE TABLE dbo.StageFinance(ExternalID nvarchar(50), EmployeeID int, CustomerID int NULL, TransactionDate date, Kind varchar(7), Amount decimal(18,2));
INSERT dbo.Department VALUES(1,'Sales'),(2,'Operations');
INSERT dbo.Employee VALUES(1,1,'Asha'),(2,2,'Ravi');
INSERT dbo.Customer VALUES(1,'Demo Customer');
GO
CREATE VIEW dbo.MonthlyFinance AS SELECT DATEFROMPARTS(YEAR(TransactionDate),MONTH(TransactionDate),1) AS MonthStart, SUM(CASE WHEN Kind='Revenue' THEN Amount ELSE 0 END) AS Revenue,SUM(CASE WHEN Kind='Expense' THEN Amount ELSE 0 END) AS Expense,SUM(CASE WHEN Kind='Revenue' THEN Amount ELSE -Amount END) AS Profit FROM dbo.FinancialTransaction GROUP BY YEAR(TransactionDate),MONTH(TransactionDate);
GO
CREATE PROCEDURE dbo.ImportFinance AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRAN;
 INSERT dbo.FinancialTransaction(ExternalID,EmployeeID,CustomerID,TransactionDate,Kind,Amount)
 SELECT s.ExternalID,s.EmployeeID,s.CustomerID,s.TransactionDate,s.Kind,s.Amount FROM dbo.StageFinance s WHERE NOT EXISTS(SELECT 1 FROM dbo.FinancialTransaction t WITH(UPDLOCK,HOLDLOCK) WHERE t.ExternalID=s.ExternalID);
 DELETE FROM dbo.StageFinance;
 COMMIT;
END;
GO
CREATE PROCEDURE dbo.FinanceReport @Start date,@EndExclusive date AS
SELECT d.Name, SUM(CASE WHEN t.Kind='Revenue' THEN t.Amount ELSE 0 END) Revenue,SUM(CASE WHEN t.Kind='Expense' THEN t.Amount ELSE 0 END) Expense,SUM(CASE WHEN t.Kind='Revenue' THEN t.Amount ELSE -t.Amount END) Profit FROM dbo.FinancialTransaction t JOIN dbo.Employee e ON e.EmployeeID=t.EmployeeID JOIN dbo.Department d ON d.DepartmentID=e.DepartmentID WHERE t.TransactionDate>=@Start AND t.TransactionDate<@EndExclusive GROUP BY d.Name;
GO
CREATE ROLE finance_reader;
GRANT SELECT ON dbo.MonthlyFinance TO finance_reader;
GRANT EXECUTE ON dbo.FinanceReport TO finance_reader;
CREATE ROLE finance_etl;
GRANT INSERT ON dbo.StageFinance TO finance_etl;
GRANT EXECUTE ON dbo.ImportFinance TO finance_etl;
GO
