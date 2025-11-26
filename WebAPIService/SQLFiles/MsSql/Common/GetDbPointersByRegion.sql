SELECT LOWER(customer_dbpointer) 
AS dbPointer 
FROM disprz_customers 
WHERE region = @region