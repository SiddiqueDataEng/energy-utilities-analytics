-- =============================================
-- Energy Utilities Analytics - Stored Procedures
-- =============================================

USE EnergyUtilitiesDW;
GO

-- =============================================
-- Initialize Energy Processing
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[InitializeEnergyProcessing]
    @ExecutionMode NVARCHAR(50) = 'INCREMENTAL',
    @ProcessingDate DATETIME2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @CurrentDate DATETIME2(3) = ISNULL(@ProcessingDate, GETDATE());
    
    BEGIN TRY
        -- Log the start of processing
        INSERT INTO [log].[ProcessingLog] (
            ProcessName, 
            ExecutionMode, 
            ProcessingDate, 
            StartTime, 
            Status
        )
        VALUES (
            'Energy_Analytics_Processing',
            @ExecutionMode,
            @CurrentDate,
            GETDATE(),
            'STARTED'
        );
        
        -- Clear staging tables if full refresh
        IF @ExecutionMode = 'FULL_REFRESH'
        BEGIN
            TRUNCATE TABLE [staging].[SmartMeterReadings];
            TRUNCATE TABLE [staging].[GridOperations];
            TRUNCATE TABLE [staging].[WeatherData];
            TRUNCATE TABLE [staging].[MarketData];
            TRUNCATE TABLE [staging].[GridAnalysis];
            
            PRINT 'Staging tables cleared for full refresh.';
        END
        
        -- Update statistics on key tables
        UPDATE STATISTICS [fact].[SmartMeterReadings];
        UPDATE STATISTICS [fact].[GridOperations];
        UPDATE STATISTICS [fact].[WeatherData];
        UPDATE STATISTICS [fact].[MarketData];
        
        PRINT 'Energy processing initialized successfully.';
        
    END TRY
    BEGIN CATCH
        DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
        DECLARE @ErrorSeverity INT = ERROR_SEVERITY();
        DECLARE @ErrorState INT = ERROR_STATE();
        
        -- Log the error
        INSERT INTO [log].[ErrorLog] (
            ProcessName,
            ErrorMessage,
            ErrorSeverity,
            ErrorState,
            ErrorTime
        )
        VALUES (
            'InitializeEnergyProcessing',
            @ErrorMessage,
            @ErrorSeverity,
            @ErrorState,
            GETDATE()
        );
        
        RAISERROR(@ErrorMessage, @ErrorSeverity, @ErrorState);
    END CATCH
END;
GO

-- =============================================
-- Finalize Energy Processing
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[FinalizeEnergyProcessing]
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @TotalRecords BIGINT = 0;
    
    BEGIN TRY
        -- Calculate total records processed
        SELECT @TotalRecords = 
            (SELECT COUNT(*) FROM [fact].[SmartMeterReadings] WHERE CAST(CreatedDate AS DATE) = CAST(GETDATE() AS DATE)) +
            (SELECT COUNT(*) FROM [fact].[GridOperations] WHERE CAST(CreatedDate AS DATE) = CAST(GETDATE() AS DATE)) +
            (SELECT COUNT(*) FROM [fact].[WeatherData] WHERE CAST(CreatedDate AS DATE) = CAST(GETDATE() AS DATE)) +
            (SELECT COUNT(*) FROM [fact].[MarketData] WHERE CAST(CreatedDate AS DATE) = CAST(GETDATE() AS DATE));
        
        -- Update processing log
        UPDATE [log].[ProcessingLog]
        SET 
            EndTime = GETDATE(),
            Status = 'COMPLETED',
            RecordsProcessed = @TotalRecords
        WHERE ProcessName = 'Energy_Analytics_Processing'
            AND Status = 'STARTED'
            AND CAST(StartTime AS DATE) = CAST(GETDATE() AS DATE);
        
        -- Update table statistics
        UPDATE STATISTICS [fact].[SmartMeterReadings];
        UPDATE STATISTICS [fact].[GridOperations];
        UPDATE STATISTICS [fact].[WeatherData];
        UPDATE STATISTICS [fact].[MarketData];
        UPDATE STATISTICS [fact].[DemandForecast];
        UPDATE STATISTICS [fact].[SolarGeneration];
        UPDATE STATISTICS [fact].[WindGeneration];
        UPDATE STATISTICS [fact].[BatteryStorage];
        UPDATE STATISTICS [fact].[CustomerAnalytics];
        UPDATE STATISTICS [fact].[SustainabilityMetrics];
        
        -- Clean up old staging data (older than 7 days)
        DELETE FROM [staging].[SmartMeterReadings] WHERE CreatedDate < DATEADD(DAY, -7, GETDATE());
        DELETE FROM [staging].[GridOperations] WHERE CreatedDate < DATEADD(DAY, -7, GETDATE());
        DELETE FROM [staging].[WeatherData] WHERE CreatedDate < DATEADD(DAY, -7, GETDATE());
        DELETE FROM [staging].[MarketData] WHERE CreatedDate < DATEADD(DAY, -7, GETDATE());
        
        SELECT @TotalRecords as TotalRecords;
        
        PRINT 'Energy processing finalized successfully. Total records processed: ' + CAST(@TotalRecords AS NVARCHAR(20));
        
    END TRY
    BEGIN CATCH
        DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
        DECLARE @ErrorSeverity INT = ERROR_SEVERITY();
        DECLARE @ErrorState INT = ERROR_STATE();
        
        -- Log the error
        INSERT INTO [log].[ErrorLog] (
            ProcessName,
            ErrorMessage,
            ErrorSeverity,
            ErrorState,
            ErrorTime
        )
        VALUES (
            'FinalizeEnergyProcessing',
            @ErrorMessage,
            @ErrorSeverity,
            @ErrorState,
            GETDATE()
        );
        
        -- Update processing log with error status
        UPDATE [log].[ProcessingLog]
        SET 
            EndTime = GETDATE(),
            Status = 'FAILED',
            ErrorMessage = @ErrorMessage
        WHERE ProcessName = 'Energy_Analytics_Processing'
            AND Status = 'STARTED'
            AND CAST(StartTime AS DATE) = CAST(GETDATE() AS DATE);
        
        RAISERROR(@ErrorMessage, @ErrorSeverity, @ErrorState);
    END CATCH
END;
GO

-- =============================================
-- Update Grid Operations Statistics
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[UpdateGridOperationsStatistics]
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRY
        -- Update grid performance metrics
        WITH GridMetrics AS (
            SELECT 
                SubstationID,
                COUNT(*) as TotalReadings,
                AVG(LoadFactor) as AvgLoadFactor,
                MAX(LoadFactor) as MaxLoadFactor,
                AVG(PowerFactor) as AvgPowerFactor,
                COUNT(CASE WHEN AlarmLevel IS NOT NULL THEN 1 END) as AlarmCount,
                AVG(Temperature) as AvgTemperature
            FROM [fact].[GridOperations]
            WHERE CAST(Timestamp AS DATE) = CAST(GETDATE() AS DATE)
            GROUP BY SubstationID
        )
        MERGE [summary].[GridPerformanceDaily] AS target
        USING (
            SELECT 
                SubstationID,
                CAST(GETDATE() AS DATE) as ReportDate,
                TotalReadings,
                AvgLoadFactor,
                MaxLoadFactor,
                AvgPowerFactor,
                AlarmCount,
                AvgTemperature,
                CASE 
                    WHEN MaxLoadFactor > 0.95 THEN 'CRITICAL'
                    WHEN MaxLoadFactor > 0.85 THEN 'HIGH'
                    WHEN AvgLoadFactor < 0.3 THEN 'LOW'
                    ELSE 'NORMAL'
                END as LoadStatus
            FROM GridMetrics
        ) AS source ON target.SubstationID = source.SubstationID 
                    AND target.ReportDate = source.ReportDate
        WHEN MATCHED THEN
            UPDATE SET 
                TotalReadings = source.TotalReadings,
                AvgLoadFactor = source.AvgLoadFactor,
                MaxLoadFactor = source.MaxLoadFactor,
                AvgPowerFactor = source.AvgPowerFactor,
                AlarmCount = source.AlarmCount,
                AvgTemperature = source.AvgTemperature,
                LoadStatus = source.LoadStatus,
                ModifiedDate = GETDATE()
        WHEN NOT MATCHED THEN
            INSERT (SubstationID, ReportDate, TotalReadings, AvgLoadFactor, MaxLoadFactor, 
                   AvgPowerFactor, AlarmCount, AvgTemperature, LoadStatus, CreatedDate)
            VALUES (source.SubstationID, source.ReportDate, source.TotalReadings, 
                   source.AvgLoadFactor, source.MaxLoadFactor, source.AvgPowerFactor, 
                   source.AlarmCount, source.AvgTemperature, source.LoadStatus, GETDATE());
        
        PRINT 'Grid operations statistics updated successfully.';
        
    END TRY
    BEGIN CATCH
        DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
        INSERT INTO [log].[ErrorLog] (ProcessName, ErrorMessage, ErrorTime)
        VALUES ('UpdateGridOperationsStatistics', @ErrorMessage, GETDATE());
        
        RAISERROR(@ErrorMessage, 16, 1);
    END CATCH
END;
GO

-- =============================================
-- Validate Forecast Accuracy
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[ValidateForecastAccuracy]
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRY
        -- Update forecast accuracy for completed forecasts
        WITH ActualDemand AS (
            SELECT 
                DATEADD(HOUR, DATEDIFF(HOUR, 0, ReadingDateTime), 0) as HourlyTimestamp,
                SUM(KWH_Usage) as ActualDemand_MW
            FROM [fact].[SmartMeterReadings]
            WHERE ReadingDateTime >= DATEADD(DAY, -1, GETDATE())
            GROUP BY DATEADD(HOUR, DATEDIFF(HOUR, 0, ReadingDateTime), 0)
        )
        UPDATE f
        SET 
            ActualDemand_MW = a.ActualDemand_MW,
            ForecastError = ABS(f.PredictedDemand_MW - a.ActualDemand_MW) / a.ActualDemand_MW
        FROM [fact].[DemandForecast] f
        INNER JOIN ActualDemand a ON f.ForecastTimestamp = a.HourlyTimestamp
        WHERE f.ActualDemand_MW IS NULL
            AND f.ForecastTimestamp <= DATEADD(HOUR, -1, GETDATE());
        
        -- Calculate model performance metrics
        WITH ModelPerformance AS (
            SELECT 
                ModelVersion,
                COUNT(*) as TotalForecasts,
                AVG(ForecastError) as MAPE,
                SQRT(AVG(POWER(PredictedDemand_MW - ActualDemand_MW, 2))) as RMSE,
                AVG(ABS(PredictedDemand_MW - ActualDemand_MW)) as MAE
            FROM [fact].[DemandForecast]
            WHERE ActualDemand_MW IS NOT NULL
                AND ForecastTimestamp >= DATEADD(DAY, -30, GETDATE())
            GROUP BY ModelVersion
        )
        MERGE [summary].[ModelPerformance] AS target
        USING ModelPerformance AS source
        ON target.ModelVersion = source.ModelVersion
        WHEN MATCHED THEN
            UPDATE SET 
                TotalForecasts = source.TotalForecasts,
                MAPE = source.MAPE,
                RMSE = source.RMSE,
                MAE = source.MAE,
                ModifiedDate = GETDATE()
        WHEN NOT MATCHED THEN
            INSERT (ModelVersion, TotalForecasts, MAPE, RMSE, MAE, CreatedDate)
            VALUES (source.ModelVersion, source.TotalForecasts, source.MAPE, 
                   source.RMSE, source.MAE, GETDATE());
        
        PRINT 'Forecast accuracy validation completed successfully.';
        
    END TRY
    BEGIN CATCH
        DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
        INSERT INTO [log].[ErrorLog] (ProcessName, ErrorMessage, ErrorTime)
        VALUES ('ValidateForecastAccuracy', @ErrorMessage, GETDATE());
        
        RAISERROR(@ErrorMessage, 16, 1);
    END CATCH
END;
GO

-- =============================================
-- Monitor Optimization Results
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[MonitorOptimizationResults]
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRY
        -- Monitor grid optimization effectiveness
        WITH OptimizationEffectiveness AS (
            SELECT 
                o.OptimizationID,
                o.ExecutionTime,
                o.ObjectiveValue,
                COUNT(c.CommandID) as TotalCommands,
                COUNT(CASE WHEN c.Status = 'EXECUTED' THEN 1 END) as ExecutedCommands,
                AVG(CASE WHEN c.Status = 'EXECUTED' 
                    THEN DATEDIFF(SECOND, c.ScheduledTime, c.ExecutedTime) END) as AvgExecutionDelay
            FROM [fact].[OptimizationResults] o
            LEFT JOIN [control].[GridCommands] c ON o.OptimizationID = c.OptimizationID
            WHERE o.CreatedDate >= DATEADD(HOUR, -24, GETDATE())
            GROUP BY o.OptimizationID, o.ExecutionTime, o.ObjectiveValue
        )
        INSERT INTO [summary].[OptimizationEffectiveness] (
            OptimizationID, ExecutionTime, ObjectiveValue, TotalCommands, 
            ExecutedCommands, AvgExecutionDelay, EffectivenessScore, CreatedDate
        )
        SELECT 
            OptimizationID,
            ExecutionTime,
            ObjectiveValue,
            TotalCommands,
            ExecutedCommands,
            AvgExecutionDelay,
            CASE 
                WHEN ExecutedCommands = 0 THEN 0
                ELSE (CAST(ExecutedCommands AS FLOAT) / TotalCommands) * 100
            END as EffectivenessScore,
            GETDATE()
        FROM OptimizationEffectiveness
        WHERE NOT EXISTS (
            SELECT 1 FROM [summary].[OptimizationEffectiveness] 
            WHERE OptimizationID = OptimizationEffectiveness.OptimizationID
        );
        
        PRINT 'Optimization results monitoring completed successfully.';
        
    END TRY
    BEGIN CATCH
        DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
        INSERT INTO [log].[ErrorLog] (ProcessName, ErrorMessage, ErrorTime)
        VALUES ('MonitorOptimizationResults', @ErrorMessage, GETDATE());
        
        RAISERROR(@ErrorMessage, 16, 1);
    END CATCH
END;
GO

-- =============================================
-- Generate Customer Insights
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[GenerateCustomerInsights]
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRY
        -- Generate customer usage insights and recommendations
        WITH CustomerInsights AS (
            SELECT 
                ca.CustomerID,
                AVG(ca.KWH_Usage) as AvgMonthlyUsage,
                AVG(ca.UsageTrend) as AvgUsageTrend,
                AVG(ca.SeasonalVariance) as AvgSeasonalVariance,
                AVG(ca.PaymentScore) as AvgPaymentScore,
                COUNT(*) as MonthsAnalyzed,
                CASE 
                    WHEN AVG(ca.UsageTrend) > 0.15 THEN 'High Usage Growth'
                    WHEN AVG(ca.UsageTrend) < -0.15 THEN 'Significant Conservation'
                    WHEN AVG(ca.SeasonalVariance) > 0.3 THEN 'High Seasonal Variation'
                    WHEN AVG(ca.PaymentScore) < 75 THEN 'Payment Risk'
                    ELSE 'Stable Customer'
                END as CustomerSegment,
                CASE 
                    WHEN AVG(ca.UsageTrend) > 0.1 THEN 'Energy Efficiency Program'
                    WHEN AVG(ca.SeasonalVariance) > 0.25 THEN 'Load Management Program'
                    WHEN AVG(ca.PaymentScore) < 80 THEN 'Payment Assistance Program'
                    ELSE 'Standard Service'
                END as RecommendedProgram
            FROM [fact].[CustomerAnalytics] ca
            WHERE ca.AnalysisDate >= DATEADD(MONTH, -12, GETDATE())
            GROUP BY ca.CustomerID
        )
        MERGE [summary].[CustomerInsights] AS target
        USING CustomerInsights AS source
        ON target.CustomerID = source.CustomerID
        WHEN MATCHED THEN
            UPDATE SET 
                AvgMonthlyUsage = source.AvgMonthlyUsage,
                AvgUsageTrend = source.AvgUsageTrend,
                AvgSeasonalVariance = source.AvgSeasonalVariance,
                AvgPaymentScore = source.AvgPaymentScore,
                MonthsAnalyzed = source.MonthsAnalyzed,
                CustomerSegment = source.CustomerSegment,
                RecommendedProgram = source.RecommendedProgram,
                ModifiedDate = GETDATE()
        WHEN NOT MATCHED THEN
            INSERT (CustomerID, AvgMonthlyUsage, AvgUsageTrend, AvgSeasonalVariance, 
                   AvgPaymentScore, MonthsAnalyzed, CustomerSegment, RecommendedProgram, CreatedDate)
            VALUES (source.CustomerID, source.AvgMonthlyUsage, source.AvgUsageTrend, 
                   source.AvgSeasonalVariance, source.AvgPaymentScore, source.MonthsAnalyzed,
                   source.CustomerSegment, source.RecommendedProgram, GETDATE());
        
        PRINT 'Customer insights generated successfully.';
        
    END TRY
    BEGIN CATCH
        DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
        INSERT INTO [log].[ErrorLog] (ProcessName, ErrorMessage, ErrorTime)
        VALUES ('GenerateCustomerInsights', @ErrorMessage, GETDATE());
        
        RAISERROR(@ErrorMessage, 16, 1);
    END CATCH
END;
GO

-- =============================================
-- Calculate Renewable Integration
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[CalculateRenewableIntegration]
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @RenewablePercent DECIMAL(5,3) = 0;
    
    BEGIN TRY
        -- Calculate current renewable energy percentage
        WITH EnergyMix AS (
            SELECT 
                SUM(CASE WHEN EnergySource IN ('SOLAR', 'WIND', 'HYDRO') 
                    THEN TotalGeneration_MW ELSE 0 END) as RenewableGeneration,
                SUM(TotalGeneration_MW) as TotalGeneration
            FROM [fact].[SustainabilityMetrics]
            WHERE ReportYear = YEAR(GETDATE())
                AND ReportMonth = MONTH(GETDATE())
        )
        SELECT @RenewablePercent = 
            CASE 
                WHEN TotalGeneration > 0 THEN RenewableGeneration / TotalGeneration
                ELSE 0
            END
        FROM EnergyMix;
        
        -- Update renewable integration summary
        MERGE [summary].[RenewableIntegration] AS target
        USING (
            SELECT 
                YEAR(GETDATE()) as ReportYear,
                MONTH(GETDATE()) as ReportMonth,
                @RenewablePercent as RenewablePercent
        ) AS source ON target.ReportYear = source.ReportYear 
                    AND target.ReportMonth = source.ReportMonth
        WHEN MATCHED THEN
            UPDATE SET 
                RenewablePercent = source.RenewablePercent,
                ModifiedDate = GETDATE()
        WHEN NOT MATCHED THEN
            INSERT (ReportYear, ReportMonth, RenewablePercent, CreatedDate)
            VALUES (source.ReportYear, source.ReportMonth, source.RenewablePercent, GETDATE());
        
        SELECT @RenewablePercent as RenewablePercent;
        
        PRINT 'Renewable integration calculation completed. Current renewable percentage: ' + 
              CAST(@RenewablePercent * 100 AS NVARCHAR(10)) + '%';
        
    END TRY
    BEGIN CATCH
        DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
        INSERT INTO [log].[ErrorLog] (ProcessName, ErrorMessage, ErrorTime)
        VALUES ('CalculateRenewableIntegration', @ErrorMessage, GETDATE());
        
        RAISERROR(@ErrorMessage, 16, 1);
    END CATCH
END;
GO

-- =============================================
-- Generate ESG Reports
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[GenerateESGReports]
    @ReportingPeriod NVARCHAR(50) = 'MONTHLY'
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRY
        DECLARE @StartDate DATE, @EndDate DATE;
        
        -- Set date range based on reporting period
        IF @ReportingPeriod = 'MONTHLY'
        BEGIN
            SET @StartDate = DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1);
            SET @EndDate = EOMONTH(GETDATE());
        END
        ELSE IF @ReportingPeriod = 'QUARTERLY'
        BEGIN
            SET @StartDate = DATEFROMPARTS(YEAR(GETDATE()), ((MONTH(GETDATE()) - 1) / 3) * 3 + 1, 1);
            SET @EndDate = EOMONTH(DATEADD(MONTH, 2, @StartDate));
        END
        ELSE -- ANNUAL
        BEGIN
            SET @StartDate = DATEFROMPARTS(YEAR(GETDATE()), 1, 1);
            SET @EndDate = DATEFROMPARTS(YEAR(GETDATE()), 12, 31);
        END
        
        -- Generate ESG metrics
        WITH ESGMetrics AS (
            SELECT 
                @ReportingPeriod as ReportingPeriod,
                @StartDate as PeriodStart,
                @EndDate as PeriodEnd,
                SUM(TotalGeneration_MW) as TotalEnergyGeneration,
                SUM(CO2_Emissions_Tons) as TotalCO2Emissions,
                AVG(CASE WHEN EnergySource IN ('SOLAR', 'WIND', 'HYDRO') 
                    THEN GenerationMixPercent ELSE 0 END) as AvgRenewablePercent,
                COUNT(DISTINCT CASE WHEN SustainabilityRating = 'EXCELLENT' 
                    THEN CONCAT(ReportYear, '-', ReportMonth) END) as ExcellentRatingMonths,
                COUNT(DISTINCT CONCAT(ReportYear, '-', ReportMonth)) as TotalMonths
            FROM [fact].[SustainabilityMetrics]
            WHERE DATEFROMPARTS(ReportYear, ReportMonth, 1) BETWEEN @StartDate AND @EndDate
        )
        INSERT INTO [reports].[ESGReports] (
            ReportingPeriod, PeriodStart, PeriodEnd, TotalEnergyGeneration,
            TotalCO2Emissions, AvgRenewablePercent, SustainabilityScore, 
            ESGRating, CreatedDate
        )
        SELECT 
            ReportingPeriod,
            PeriodStart,
            PeriodEnd,
            TotalEnergyGeneration,
            TotalCO2Emissions,
            AvgRenewablePercent,
            CASE 
                WHEN AvgRenewablePercent > 0.5 THEN 95
                WHEN AvgRenewablePercent > 0.3 THEN 80
                WHEN AvgRenewablePercent > 0.15 THEN 65
                ELSE 50
            END as SustainabilityScore,
            CASE 
                WHEN AvgRenewablePercent > 0.5 THEN 'A+'
                WHEN AvgRenewablePercent > 0.3 THEN 'A'
                WHEN AvgRenewablePercent > 0.15 THEN 'B'
                ELSE 'C'
            END as ESGRating,
            GETDATE()
        FROM ESGMetrics;
        
        PRINT 'ESG reports generated successfully for ' + @ReportingPeriod + ' period.';
        
    END TRY
    BEGIN CATCH
        DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
        INSERT INTO [log].[ErrorLog] (ProcessName, ErrorMessage, ErrorTime)
        VALUES ('GenerateESGReports', @ErrorMessage, GETDATE());
        
        RAISERROR(@ErrorMessage, 16, 1);
    END CATCH
END;
GO

PRINT 'Energy Utilities Analytics stored procedures created successfully.';