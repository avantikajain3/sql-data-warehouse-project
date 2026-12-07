/*
==============================================================================
Quality Checks 
================================================================================
script Purpose :
This script performs various quality checks for data consistency accuracy,
and standardization across the silver schema. It include checks for;
-Null or duplicate primary keys.
-Unwanted spaces in string fields.
-Data standardization and cosistency 
-Invalid date ranges and orders
Data consistency between related fields

Using Notes:
   -Run these checks after data Loading Silver Layer.
   -Investigate and resolve ant discrepancies found during the checks,
============================================================================
*/


--===============================================================================
-- Checking standardization of crm_cust_info table 
-- Check For Nulls or Duplicates in primary key
-- Expectation: No Result

SELECT 
cst_id,
COUNT(*)
FROM bronze.crm_cust_info
GROUP BY cst_id
HAVING COUNT(*) >1 OR cst_id IS NULL
----------------------------------------------------------------------------
--CHECK UNWANTED SPACES IN ALL STRINGS 
--EXPECTED RESULT: NO RESULT

SELECT cst_firstname 
FROM bronze.crm_cust_info
WHERE cst_firstname != TRIM(cst_firstname) 


SELECT cst_lastname 
FROM bronze.crm_cust_info
WHERE cst_lastname != TRIM(cst_lastname) 

SELECT cst_gndr 
FROM bronze.crm_cust_info
WHERE cst_gndr != TRIM(cst_gndr) 

SELECT cst_key 
FROM bronze.crm_cust_info
WHERE cst_key != TRIM(cst_key) 

-- CHECKING STANDARDIZATION & CONSISTENCY

SELECT *
FROM bronze.crm_cust_info

--==========================================================================================
--Checking standardization of crm_prd_info
--Check for Nulls and Duplicates in primary key
-- Expection: No Results 

SELECT
prd_id,
COUNT(*)
FROM bronze.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) >1 OR prd_id IS NULL

SELECT * FROM bronze.crm_sales_details

SELECT DISTINCT cntry
FROM silver.erp_loc_a101
ORDER BY cntry


SELECT cst_firstname 
FROM silver.crm_cust_info
WHERE cst_firstname != TRIM(cst_firstname) 


SELECT cst_lastname 
FROM silver.crm_cust_info
WHERE cst_lastname != TRIM(cst_lastname) 

SELECT cst_gndr 
FROM silver.crm_cust_info
WHERE cst_gndr != TRIM(cst_gndr) 

SELECT cst_key 
FROM silver.crm_cust_info
WHERE cst_key != TRIM(cst_key) 

-- CHECKING STANDARDIZATION & CONSISTENCY

SELECT DISTINCT cst_marital_status
FROM silver.crm_cust_info



SELECT 
cst_id,
COUNT(*)
FROM silver.crm_cust_info
GROUP BY cst_id
HAVING COUNT(*) >1 OR cst_id IS NULL

select * from silver.crm_cust_info


/*EXEC sp_rename
'silver.crm_cust_info.cst_material_status',
'cst_marital_status','COLUMN';*/

SELECT *
FROM silver.crm_cust_info

--========================================================================================
-- DIVIDING PRD_KEY INTP TWQ CAT_ID AND PRD_KEY

SELECT 
prd_id,
prd_key,
REPLACE (SUBSTRING (prd_key,1,5), '-','_') AS cat_id,
SUBSTRING (prd_key,7,LEN(prd_key)) AS prd_key,
prd_nm,
prd_cost,
prd_line,
prd_start_dt,
prd_end_dt
FROM bronze.crm_prd_info
WHERE SUBSTRING (prd_key,7,LEN(prd_key)) NOT IN  --checking weather any prd have orders or not
(SELECT prd_key FROM bronze.crm_sales_details)

--================================================================================================
-- cheking for unwanted spaces 

SELECT prd_nm
FROM silver.crm_prd_info
WHERE prd_nm != TRIM(prd_nm)

--checking for nulls and negative number

SELECT prd_cost
FROM silver.crm_prd_info
WHERE prd_cost < 0 OR prd_cost IS NULL 

-- data standardization and consistency
SELECT DISTINCT prd_line 
FROM silver.crm_prd_info

-- CHECK FOR INVALID DATE ORDERS
 SELECT* 
 FROM silver.crm_prd_info
 WHERE prd_end_dt < prd_start_dt

 SELECT *
 FROM silver.crm_prd_info

 --====================================================================================

 -- checking errors in table crm.sales.details

 SELECT 
 NULLIF (sls_order_dt, 0) sls_order_dt
 FROM bronze.crm_sales_details
 WHERE  sls_order_dt  <=0 
 OR LEN (sls_order_dt) != 8
 OR sls_order_dt > 20500101
 OR sls_order_dt < 19000101

 --checking data consistency in sales,price,quantity
 -->> Sales = Quantity * Price
 -- >> Value must not be NULL ,zero, or negative

 SELECT DISTINCT
 sls_sales,
 sls_quantity,
 sls_price
FROM silver.crm_sales_details
WHERE sls_sales != sls_quantity*sls_price
OR sls_sales IS NULL OR sls_quantity IS NULL OR sls_price IS NULL
OR sls_sales <=0 OR sls_quantity <=0 OR sls_price <=0
ORDER BY sls_sales,sls_quantity,sls_price

SELECT * FROM
silver.crm_sales_details

--======================================================================================
-- Checking data standardization of table bronze.erp_cust_az12 AND CORRCTING IT 
/*
SELECT 
cid AS old_cid,
bdate,
gen,

CASE WHEN  LEN(cid) >10  
     THEN RIGHT(cid,10)
     ELSE cid
END cid
FROM bronze.erp_cust_az12

THIS CODE IS FOR CORRECTION OF cid COLOUMN ISME STARTING KE LETTER HATANE THE 'NAS' YE CODE MENE LIKHA HAI SIR KA CODE NICHE H 
*/

SELECT 

CASE WHEN cid LIKE 'NAS%' 
     THEN SUBSTRING (cid, 4, LEN(cid))
     ELSE cid
END cid,
bdate,
gen

FROM bronze.erp_cust_az12

--CHECKING BDATE

SELECT DISTINCT
bdate
FROM silver.erp_cust_az12
WHERE bdate < '1924-01-01' OR bdate > GETDATE()

-- Checking gndr

SELECT DISTINCT gen 
FROM silver.erp_cust_az12


-- DETERMINIG PROBLEMS IN TABLE erp_loc_a101 location

SELECT *
FROM bronze.erp_loc_a101


-- DETERMINING PROBLEM IN erp_px_cat_g1v2
SELECT *
FROM bronze.erp_px_cat_g1v2
-- we have checked every thing there is no bad data in this table

