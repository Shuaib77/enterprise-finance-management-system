USE EnterpriseFinance;
INSERT dbo.StageFinance VALUES ('TX001',1,1,'20260105','Revenue',50000),('TX002',2,1,'20260106','Expense',12000),('TX003',1,1,'20260201','Revenue',70000);
EXEC dbo.ImportFinance;
SELECT * FROM dbo.MonthlyFinance ORDER BY MonthStart;
EXEC dbo.FinanceReport '20260101','20260301';
-- Subquery: transactions above average
SELECT * FROM dbo.FinancialTransaction WHERE Amount > (SELECT AVG(Amount) FROM dbo.FinancialTransaction);
-- CTE: rank departments by net contribution
WITH Totals AS (SELECT e.DepartmentID,SUM(CASE WHEN t.Kind='Revenue' THEN t.Amount ELSE -t.Amount END) Net FROM dbo.FinancialTransaction t JOIN dbo.Employee e ON e.EmployeeID=t.EmployeeID GROUP BY e.DepartmentID)
SELECT d.Name,Net,DENSE_RANK() OVER(ORDER BY Net DESC) AS NetRank FROM Totals JOIN dbo.Department d ON d.DepartmentID=Totals.DepartmentID;
