/*
====================================================================================================
Stored Procedure: Load Silver Layer (Bronze -> Silver)
===================================================================================================
Script Purpose:
This stored procedure performes the ETL (Extract, Transform, Load) process to populate the 'silver' schema tables 
from the 'bronze' schema .
Action Performed:
   -Truncates Silver Tables.
   -Inserts transformed and cleansed data from Bronze into Silver tables.

Paremeters:
None.
This stored procedure does not accept any parameters or return any values.

Usage Example:
 EXEC Silver.load_silver
==================================================================================================
*/

CREATE OR ALTER PROCEDURE silver.load_silver  AS
BEGIN 
DECLARE @start_time DATETIME , @end_time DATETIME, @batch_start_time DATETIME , @batch_end_time DATETIME;

BEGIN TRY

        -- Correcting and updating data of crm cust info in silver layer
            SET @batch_start_time = GETDATE();
            PRINT '=======================================================';
            PRINT 'Loding Silver Layer';
            PRINT '=======================================================';

            PRINT '----------------------------------';
            PRINT 'Loding CRM Tables';
            PRINT '-----------------------------------';

        SET @start_time = GETDATE();

        PRINT '>> Truncating table silver.crm_cust_info'
        TRUNCATE TABLE silver.crm_cust_info         PRINT '>> LOADING TABLE silver.crm_cust_info'
        INSERT INTO silver.crm_cust_info
        (
        cst_id,
        cst_key,
        cst_firstname,
        cst_lastname,
        cst_marital_status,
        cst_gndr,
        cst_create_date
        )
        -- CORRECTING DUPLICATE CST_ID AND NULL
        -- CORRECTING SPACE IN STRING
        SELECT 
         cst_id,
         cst_key,
        TRIM(cst_firstname) AS cst_firstname,
        TRIM(cst_lastname) AS cst_lastname,

        CASE WHEN UPPER (TRIM(cst_marital_status)) = 'S' THEN 'Single' --normalizing marital status
             WHEN UPPER (TRIM(cst_marital_status)) = 'M' THEN 'Married'
             ELSE 'n/a'
        END cst_marital_status,
        CASE WHEN UPPER (TRIM(cst_gndr)) = 'F' THEN 'Female' --normalizing gender 
             WHEN UPPER (TRIM(cst_gndr)) = 'M' THEN 'Male'
             ELSE 'n/a'
        END cst_gndr,

        cst_create_date

        FROM(
        SELECT 
        *,
        ROW_NUMBER() OVER(PARTITION BY cst_id ORDER BY cst_create_date DESC) as flag_last
        FROM bronze.crm_cust_info
        WHERE cst_id IS NOT NULL
        )t WHERE flag_last = 1
        SET @end_time =GETDATE();
        PRINT '>> Load Duration '+ CAST(DATEDIFF(SECOND,@start_time,@end_time) AS VARCHAR)+'Seconds';
        PRINT '>>-------';

        --===========================================================================
        -- standardizing and filtering crm_prd_info

         /*CASE UPPER (TRIM(prd_line))
         WHEN  'M' THEN 'Mountain'
         WHEN  'R' THEN 'Road' 
         WHEN  'S' THEN 'Other Sales'  -- we can also use this code for simple value mapping if dont want to write repetative code
         WHEN   'T' THEN 'Touring'
         */
        
        SET @start_time=GETDATE();
        PRINT '>> Truncating table silver.crm_prd_info'
        TRUNCATE TABLE silver.crm_prd_info
        PRINT '>> Inserting Data into silver.crm_prd_info'

        INSERT INTO silver.crm_prd_info
        (
        prd_id,
        cat_id,
        prd_key,
        prd_nm,
        prd_cost,
        prd_line,
        prd_start_dt,
        prd_end_dt
        )

        SELECT 
        prd_id,
        REPLACE (SUBSTRING (prd_key,1,5), '-','_') AS cat_id, -- Extract category ID
        SUBSTRING (prd_key,7,LEN(prd_key)) AS prd_key, -- Extract product key
        prd_nm,
        ISNULL(prd_cost, 0)AS prd_cost,
        CASE WHEN UPPER (TRIM (Prd_line)) = 'M' THEN 'Mountain' 
             WHEN UPPER (TRIM (Prd_line)) = 'R' THEN 'Road'   
             WHEN UPPER (TRIM (Prd_line)) = 'S' THEN 'Other Sales'
             WHEN UPPER (TRIM (Prd_line)) = 'T' THEN 'Touring'
             ELSE 'n/a'
        END AS prd_line, -- Map product line codes to discriptive values
        CAST (prd_start_dt AS DATE) AS prd_start_dt,
        CAST (LEAD (prd_start_dt) OVER (PARTITION BY prd_key ORDER BY prd_start_dt )-1 AS DATE) prd_end_dt -- correct start date and date 
        FROM bronze.crm_prd_info
        SET @end_time =GETDATE();
        PRINT '>> Load Duration '+ CAST(DATEDIFF(SECOND,@start_time,@end_time) AS VARCHAR)+'Seconds';
        PRINT '>>-------';



        --==============================================================================
        --Standardizing and Correcting table crm_sales_details
        
        SET @start_time = GETDATE();
        PRINT '>> Truncating table silver.crm_sales_details'
        TRUNCATE TABLE silver.crm_sales_details
        PRINT '>> Inserting Data into silver.crm_sales_details'

        INSERT INTO silver.crm_sales_details
        (
        sls_ord_num ,
        sls_prd_key ,
        sls_cust_id  ,
        sls_order_dt,
        sls_ship_dt ,
        sls_due_dt ,
        sls_sales ,
        sls_quantity,
        sls_price

        ) 
        SELECT
        sls_ord_num ,
        sls_prd_key ,
        sls_cust_id  ,

        CASE WHEN sls_order_dt = 0 OR LEN(sls_order_dt) != 8 THEN NULL
             ELSE CAST(CAST(sls_order_dt AS VARCHAR)AS DATE)
        END AS sls_order_dt,

        CASE WHEN sls_ship_dt = 0 OR LEN(sls_ship_dt) != 8 THEN NULL
             ELSE CAST(CAST(sls_ship_dt AS VARCHAR)AS DATE)
        END AS sls_ship_dt,
 
        CASE WHEN sls_due_dt = 0 OR LEN(sls_due_dt) != 8 THEN NULL
             ELSE CAST(CAST(sls_due_dt AS VARCHAR)AS DATE)
        END AS sls_due_dt,

        CASE WHEN sls_sales IS NULL OR sls_sales <= 0 or sls_sales != sls_quantity * ABS(sls_price) 
             THEN  sls_quantity * ABS(sls_price)
             ELSE sls_sales                              -- Correcting Data in sales,quantity,price -- Sales = quantity*price
             END AS sls_sales,

        sls_quantity,

        CASE WHEN sls_price IS NULL OR  sls_price <= 0
             THEN sls_sales/NULLIF(sls_quantity, 0)
             ELSE sls_price
        END sls_price
 
        FROM bronze.crm_sales_details
        SET @end_time =GETDATE();
        PRINT '>> Load Duration '+ CAST(DATEDIFF(SECOND,@start_time,@end_time) AS VARCHAR)+'Seconds';
        PRINT '>>-------';


        --======================================================================================
        -- correcting and inserting table bronze.erp_cust_az12  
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
        SET @start_time= GETDATE();
        PRINT '>> Truncating table silver.erp_cust_az12'
        TRUNCATE TABLE silver.erp_cust_az12
        PRINT '>> Inserting Data into silver.erp_cust_az12'

        INSERT INTO silver.erp_cust_az12
        (cid,
        bdate,
        gen
        )
        SELECT

        CASE WHEN cid LIKE 'NAS%' 
             THEN SUBSTRING (cid, 4, LEN(cid))
             ELSE cid
        END cid,
        CASE WHEN bdate > GETDATE() THEN NULL  -- CORRECTING bdate which is greater then current date
        ELSE bdate
        END bdate,

        CASE WHEN UPPER (TRIM (gen)) IN ('F','FEMALE') THEN 'Female'
             WHEN UPPER (TRIM (gen)) IN ('M','MALE') THEN 'Male'
             ELSE 'n/a'
        END AS gen

        FROM bronze.erp_cust_az12
        SET @end_time =GETDATE();
        PRINT '>> Load Duration '+ CAST(DATEDIFF(SECOND,@start_time,@end_time) AS VARCHAR)+'Seconds';
        PRINT '>>-------';


        --===================================================================
        --Correcting problem in erp_loc_a101
        SET @start_time = GETDATE();
        PRINT '>> Truncating table silver.erp_loc_a101'
        TRUNCATE TABLE silver.erp_loc_a101
        PRINT '>> Inserting Data into silver.erp_loc_a101'

        INSERT INTO silver.erp_loc_a101
        (
        cid,
        cntry
        )
        SELECT 
        REPLACE (cid,'-','') cid,
        CASE WHEN TRIM(cntry) = 'DE' THEN 'Germany'
             WHEN TRIM(cntry) IN ('US','USA') THEN 'United States'
             WHEN TRIM(cntry) = '' OR cntry IS NULL THEN 'n/a'
             ELSE TRIM(cntry)
        END cntry
        FROM bronze.erp_loc_a101
        SET @end_time =GETDATE();
        PRINT '>> Load Duration '+ CAST(DATEDIFF(SECOND,@start_time,@end_time) AS VARCHAR)+'Seconds';
        PRINT '>>-------';


        --=================================================================================
        --correcting and loading erp_px_cat 
        SET @start_time = GETDATE();
        PRINT '>> Truncating table silver.erp_px_cat_g1v2'
        TRUNCATE TABLE silver.erp_px_cat_g1v2
        PRINT '>> Inserting Data into silver.erp_px_cat_g1v2'
        INSERT INTO silver.erp_px_cat_g1v2
        (
        id,
        cat,
        subcat,
        maintenance
        )
        SELECT
        id,
        cat,
        subcat,
        maintenance
        FROM bronze.erp_px_cat_g1v2
        SET @end_time =GETDATE();
        PRINT '>> Load Duration '+ CAST(DATEDIFF(SECOND,@start_time,@end_time) AS VARCHAR)+'Seconds';
        PRINT '>>-------';

        SET @batch_end_time=GETDATE();
        PRINT '========================================';
        PRINT 'Loading Silver layer is compeleted';
        PRINT '  - Total Load Duration: ' + CAST(DATEDIFF (SECOND, @batch_start_time, @batch_end_time)AS VARCHAR)+'Seconds';
        PRINT '=========================================';
   END TRY
   BEGIN CATCH
   PRINT'=============================================='
   PRINT'ERROR OCCURED DURING LOADING BRONZE LAYER'
   PRINT'Error Message' + ERROR_MESSAGE();
   PRINT'Error Message' + CAST (ERROR_NUMBER() AS NVARCHAR);
   PRINT'Error Message' + CAST (ERROR_STATE()AS NVARCHAR);
   PRINT'=============================================='
   END CATCH
END
