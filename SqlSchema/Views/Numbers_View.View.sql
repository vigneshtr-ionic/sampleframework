CREATE OR ALTER  VIEW [dbo].[Numbers_View]
AS
with CTE as  
(  
 select 1 Number  
 union all  
 select Number +1 from CTE where Number<100  
)  
  
select *from CTE
GO