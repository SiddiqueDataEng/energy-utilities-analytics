-- =====================================================
-- Energy & Utilities Analytics - Monitoring & Alerting Procedures
-- =====================================================

USE EnergyUtilitiesDB;
GO

-- =====================================================
-- Real-Time Grid Monitoring Procedures
-- =====================================================

-- Grid Performance Monitoring
CREATE PROCEDURE Energy.sp_MonitorGridPerformance
    @AlertThresholdMinutes INT = 5,
    @CriticalThresholdMinutes INT = 15
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Create comprehensive grid performance monitoring
    WITH GridMetrics AS (
        SELECT 
            go.GridSectionID,
            gs.SectionName,
            gs.Region,
            gs.Capacity,
            -- Current performance metrics
            AVG(go.LoadPercentage) as CurrentLoad,
            AVG(go.Voltage) as CurrentVoltage,
            AVG(go.Frequency) as CurrentFrequency,
            COUNT(CASE WHEN go.AlertLevel = 'Critical' THEN 1 END) as CriticalAlerts,
            COUNT(CASE WHEN go.AlertLevel = 'Warning' THEN 1 END) as WarningAlerts,
            MAX(go.LastUpdated) as LastUpdate,
            -- Calculate stability metrics
            STDEV(go.LoadPercentage) as LoadVariability,
            STDEV(go.Voltage) as VoltageVariability,
            STDEV(go.Frequency) as FrequencyVariability,
            -- Outage tracking
            COUNT(CASE WHEN go.Status = 'Offline' THEN 1 END) as OfflineComponents,
            COUNT(*) as TotalComponents
        FROM Energy.Grid_Operations go
        INNER JOIN Energy.Grid_Sections gs ON go.GridSectionID = gs.GridSectionID
        WHERE go.Timestamp >= DATEADD(MINUTE, -@AlertThresholdMinutes, GETDATE())
        GROUP BY go.GridSectionID, gs.SectionName, gs.Region, gs.Capacity
    ),
    PerformanceAnalysis AS (
        SELECT 
            gm.*,
            -- Performance status determination
            CASE 
                WHEN gm.CurrentLoad > 95 THEN 'CRITICAL_OVERLOAD'
                WHEN gm.CurrentLoad > 85 THEN 'HIGH_LOAD'
                WHEN gm.CurrentVoltage < 0.95 OR gm.CurrentVoltage > 1.05 THEN 'VOLTAGE_ISSUE'
                WHEN gm.CurrentFrequency < 59.95 OR gm.CurrentFrequency > 60.05 THEN 'FREQUENCY_ISSUE'
                WHEN gm.OfflineComponents > 0 THEN 'COMPONENT_OFFLINE'
                WHEN gm.LoadVariability > 10 THEN 'UNSTABLE_LOAD'
                WHEN DATEDIFF(MINUTE, gm.LastUpdate, GETDATE()) > @CriticalThresholdMinutes THEN 'DATA_STALE'
                ELSE 'NORMAL'
            END as PerformanceStatus,
            
            -- Risk scoring
            (CASE WHEN gm.CurrentLoad > 95 THEN 40 ELSE 0 END) +
            (CASE WHEN gm.CurrentLoad > 85 THEN 20 ELSE 0 END) +
            (CASE WHEN gm.CurrentVoltage < 0.95 OR gm.CurrentVoltage > 1.05 THEN 30 ELSE 0 END) +
            (CASE WHEN gm.CurrentFrequency < 59.95 OR gm.CurrentFrequency > 60.05 THEN 35 ELSE 0 END) +
            (gm.OfflineComponents * 15) +
            (CASE WHEN gm.LoadVariability > 10 THEN 20 ELSE 0 END) +
            (gm.CriticalAlerts * 10) +
            (gm.WarningAlerts * 5) as RiskScore,
            
            -- Estimated customers affected
            CASE 
                WHEN gm.OfflineComponents > 0 THEN gm.Capacity * 0.8 -- 80% of capacity as customer estimate
                WHEN gm.CurrentLoad > 95 THEN gm.Capacity * 0.6 -- Potential brownout affects 60%
                ELSE 0
            END as EstimatedCustomersAffected
        FROM GridMetrics gm
    ),
    AlertGeneration AS (
        SELECT 
            pa.*,
            -- Generate alert messages
            CASE pa.PerformanceStatus
                WHEN 'CRITICAL_OVERLOAD' THEN 'CRITICAL: Grid section ' + pa.SectionName + ' is at ' + CAST(CAST(pa.CurrentLoad AS INT) AS NVARCHAR(10)) + '% capacity. Immediate load shedding required.'
                WHEN 'HIGH_LOAD' THEN 'WARNING: Grid section ' + pa.SectionName + ' is at ' + CAST(CAST(pa.CurrentLoad AS INT) AS NVARCHAR(10)) + '% capacity. Monitor closely.'
                WHEN 'VOLTAGE_ISSUE' THEN 'ALERT: Voltage anomaly in ' + pa.SectionName + '. Current: ' + CAST(CAST(pa.CurrentVoltage AS DECIMAL(4,2)) AS NVARCHAR(10)) + ' pu'
                WHEN 'FREQUENCY_ISSUE' THEN 'ALERT: Frequency deviation in ' + pa.SectionName + '. Current: ' + CAST(CAST(pa.CurrentFrequency AS DECIMAL(5,2)) AS NVARCHAR(10)) + ' Hz'
                WHEN 'COMPONENT_OFFLINE' THEN 'ALERT: ' + CAST(pa.OfflineComponents AS NVARCHAR(10)) + ' components offline in ' + pa.SectionName
                WHEN 'UNSTABLE_LOAD' THEN 'WARNING: Load instability detected in ' + pa.SectionName + '. Variability: ' + CAST(CAST(pa.LoadVariability AS DECIMAL(5,1)) AS NVARCHAR(10)) + '%'
                WHEN 'DATA_STALE' THEN 'WARNING: No recent data from ' + pa.SectionName + '. Last update: ' + CONVERT(NVARCHAR(20), pa.LastUpdate, 120)
                ELSE 'INFO: ' + pa.SectionName + ' operating normally'
            END as AlertMessage,
            
            -- Priority level
            CASE 
                WHEN pa.RiskScore >= 80 THEN 1 -- Critical
                WHEN pa.RiskScore >= 60 THEN 2 -- High
                WHEN pa.RiskScore >= 40 THEN 3 -- Medium
                WHEN pa.RiskScore >= 20 THEN 4 -- Low
                ELSE 5 -- Info
            END as AlertPriority,
            
            -- Recommended actions
            CASE pa.PerformanceStatus
                WHEN 'CRITICAL_OVERLOAD' THEN 'Execute emergency load shedding protocol. Contact system operator immediately.'
                WHEN 'HIGH_LOAD' THEN 'Prepare for potential load shedding. Activate demand response programs.'
                WHEN 'VOLTAGE_ISSUE' THEN 'Check voltage regulators and transformer taps. Verify reactive power compensation.'
                WHEN 'FREQUENCY_ISSUE' THEN 'Check generator governor settings. Verify system inertia and load-generation balance.'
                WHEN 'COMPONENT_OFFLINE' THEN 'Dispatch maintenance crew. Assess impact on system reliability.'
                WHEN 'UNSTABLE_LOAD' THEN 'Investigate load fluctuations. Check for equipment malfunctions or unusual demand patterns.'
                WHEN 'DATA_STALE' THEN 'Check communication systems and SCADA equipment. Verify sensor functionality.'
                ELSE 'Continue normal monitoring'
            END as RecommendedActions
        FROM PerformanceAnalysis pa
    )
    SELECT 
        ag.GridSectionID,
        ag.SectionName,
        ag.Region,
        ag.PerformanceStatus,
        ag.AlertPriority,
        ag.AlertMessage,
        ag.RecommendedActions,
        CAST(ag.CurrentLoad AS DECIMAL(5,1)) as CurrentLoadPercent,
        CAST(ag.CurrentVoltage AS DECIMAL(4,2)) as CurrentVoltagePU,
        CAST(ag.CurrentFrequency AS DECIMAL(5,2)) as CurrentFrequencyHz,
        ag.CriticalAlerts,
        ag.WarningAlerts,
        CAST(ag.RiskScore AS INT) as RiskScore,
        CAST(ag.EstimatedCustomersAffected AS INT) as EstimatedCustomersAffected,
        ag.LastUpdate,
        GETDATE() as MonitoringTimestamp
    FROM AlertGeneration ag
    WHERE ag.PerformanceStatus != 'NORMAL' OR ag.AlertPriority <= 4
    ORDER BY ag.AlertPriority, ag.RiskScore DESC;
    
    -- Insert alerts into monitoring table
    INSERT INTO Energy.Grid_Alerts (
        GridSectionID, AlertType, AlertPriority, AlertMessage, 
        RecommendedActions, RiskScore, CustomersAffected, AlertTimestamp
    )
    SELECT 
        ag.GridSectionID,
        ag.PerformanceStatus,
        ag.AlertPriority,
        ag.AlertMessage,
        ag.RecommendedActions,
        ag.RiskScore,
        ag.EstimatedCustomersAffected,
        GETDATE()
    FROM AlertGeneration ag
    WHERE ag.PerformanceStatus != 'NORMAL' 
      AND NOT EXISTS (
          SELECT 1 FROM Energy.Grid_Alerts ga 
          WHERE ga.GridSectionID = ag.GridSectionID 
            AND ga.AlertType = ag.PerformanceStatus 
            AND ga.AlertTimestamp >= DATEADD(MINUTE, -@AlertThresholdMinutes, GETDATE())
      );
END
GO

-- Smart Meter Data Quality Monitoring
CREATE PROCEDURE Energy.sp_MonitorMeterDataQuality
    @QualityThreshold DECIMAL(5,2) = 95.0,
    @TimeWindowHours INT = 24
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Monitor smart meter data quality and identify issues
    WITH MeterQualityMetrics AS (
        SELECT 
            smr.MeterID,
            cm.CustomerID,
            cm.CustomerName,
            cm.ServiceAddress,
            COUNT(*) as ExpectedReadings,
            COUNT(CASE WHEN smr.ReadingValue IS NOT NULL THEN 1 END) as ActualReadings,
            COUNT(CASE WHEN smr.DataQualityFlag = 'Valid' THEN 1 END) as ValidReadings,
            COUNT(CASE WHEN smr.DataQualityFlag = 'Estimated' THEN 1 END) as EstimatedReadings,
            COUNT(CASE WHEN smr.DataQualityFlag = 'Invalid' THEN 1 END) as InvalidReadings,
            COUNT(CASE WHEN smr.DataQualityFlag = 'Missing' THEN 1 END) as MissingReadings,
            -- Calculate quality percentages
            CAST(COUNT(CASE WHEN smr.ReadingValue IS NOT NULL THEN 1 END) * 100.0 / COUNT(*) AS DECIMAL(5,2)) as DataAvailability,
            CAST(COUNT(CASE WHEN smr.DataQualityFlag = 'Valid' THEN 1 END) * 100.0 / COUNT(*) AS DECIMAL(5,2)) as DataValidity,
            -- Identify data anomalies
            COUNT(CASE WHEN smr.ReadingValue < 0 THEN 1 END) as NegativeReadings,
            COUNT(CASE WHEN smr.ReadingValue > 1000 THEN 1 END) as ExcessiveReadings, -- Assuming 1000 kWh/day is excessive
            -- Communication metrics
            MAX(smr.ReadingTimestamp) as LastReading,
            MIN(smr.ReadingTimestamp) as FirstReading,
            AVG(DATEDIFF(MINUTE, LAG(smr.ReadingTimestamp) OVER (PARTITION BY smr.MeterID ORDER BY smr.ReadingTimestamp), smr.ReadingTimestamp)) as AvgReadingInterval
        FROM Energy.Smart_Meter_Readings smr
        INNER JOIN Energy.Customer_Meters cm ON smr.MeterID = cm.MeterID
        WHERE smr.ReadingTimestamp >= DATEADD(HOUR, -@TimeWindowHours, GETDATE())
        GROUP BY smr.MeterID, cm.CustomerID, cm.CustomerName, cm.ServiceAddress
    ),
    QualityAssessment AS (
        SELECT 
            mqm.*,
            -- Overall quality score
            (mqm.DataAvailability * 0.4 + mqm.DataValidity * 0.6) as OverallQualityScore,
            
            -- Issue classification
            CASE 
                WHEN mqm.DataAvailability < 50 THEN 'COMMUNICATION_FAILURE'
                WHEN mqm.DataValidity < 70 THEN 'DATA_QUALITY_ISSUE'
                WHEN mqm.NegativeReadings > 0 THEN 'INVALID_READINGS'
                WHEN mqm.ExcessiveReadings > mqm.ActualReadings * 0.1 THEN 'ANOMALOUS_CONSUMPTION'
                WHEN DATEDIFF(HOUR, mqm.LastReading, GETDATE()) > 2 THEN 'COMMUNICATION_GAP'
                WHEN mqm.AvgReadingInterval > 90 THEN 'IRREGULAR_REPORTING' -- Expected every 60 minutes
                WHEN (mqm.DataAvailability * 0.4 + mqm.DataValidity * 0.6) < @QualityThreshold THEN 'QUALITY_BELOW_THRESHOLD'
                ELSE 'NORMAL'
            END as QualityStatus,
            
            -- Priority based on impact
            CASE 
                WHEN mqm.DataAvailability < 50 THEN 1 -- Critical
                WHEN mqm.DataValidity < 70 THEN 2 -- High
                WHEN mqm.NegativeReadings > 0 OR mqm.ExcessiveReadings > mqm.ActualReadings * 0.1 THEN 2 -- High
                WHEN DATEDIFF(HOUR, mqm.LastReading, GETDATE()) > 2 THEN 3 -- Medium
                WHEN (mqm.DataAvailability * 0.4 + mqm.DataValidity * 0.6) < @QualityThreshold THEN 3 -- Medium
                ELSE 4 -- Low
            END as IssuePriority
        FROM MeterQualityMetrics mqm
    ),
    IssueReporting AS (
        SELECT 
            qa.*,
            -- Generate issue descriptions
            CASE qa.QualityStatus
                WHEN 'COMMUNICATION_FAILURE' THEN 'Meter ' + qa.MeterID + ' has severe communication issues. Only ' + CAST(CAST(qa.DataAvailability AS INT) AS NVARCHAR(10)) + '% data availability.'
                WHEN 'DATA_QUALITY_ISSUE' THEN 'Meter ' + qa.MeterID + ' has data quality problems. Only ' + CAST(CAST(qa.DataValidity AS INT) AS NVARCHAR(10)) + '% valid readings.'
                WHEN 'INVALID_READINGS' THEN 'Meter ' + qa.MeterID + ' reporting invalid readings. ' + CAST(qa.NegativeReadings AS NVARCHAR(10)) + ' negative values detected.'
                WHEN 'ANOMALOUS_CONSUMPTION' THEN 'Meter ' + qa.MeterID + ' showing unusual consumption patterns. ' + CAST(qa.ExcessiveReadings AS NVARCHAR(10)) + ' excessive readings.'
                WHEN 'COMMUNICATION_GAP' THEN 'Meter ' + qa.MeterID + ' has not reported for ' + CAST(DATEDIFF(HOUR, qa.LastReading, GETDATE()) AS NVARCHAR(10)) + ' hours.'
                WHEN 'IRREGULAR_REPORTING' THEN 'Meter ' + qa.MeterID + ' has irregular reporting intervals. Average: ' + CAST(CAST(qa.AvgReadingInterval AS INT) AS NVARCHAR(10)) + ' minutes.'
                WHEN 'QUALITY_BELOW_THRESHOLD' THEN 'Meter ' + qa.MeterID + ' quality score (' + CAST(CAST(qa.OverallQualityScore AS DECIMAL(4,1)) AS NVARCHAR(10)) + '%) below threshold.'
                ELSE 'Meter ' + qa.MeterID + ' operating normally'
            END as IssueDescription,
            
            -- Recommended actions
            CASE qa.QualityStatus
                WHEN 'COMMUNICATION_FAILURE' THEN 'Check meter communication equipment. Verify network connectivity. Consider meter replacement if hardware failure.'
                WHEN 'DATA_QUALITY_ISSUE' THEN 'Calibrate meter sensors. Check for environmental interference. Review data validation rules.'
                WHEN 'INVALID_READINGS' THEN 'Inspect meter installation. Check for tampering or damage. Verify CT/PT ratios.'
                WHEN 'ANOMALOUS_CONSUMPTION' THEN 'Investigate customer usage patterns. Check for meter bypass or theft. Verify load calculations.'
                WHEN 'COMMUNICATION_GAP' THEN 'Check communication infrastructure. Reset communication modules. Verify network coverage.'
                WHEN 'IRREGULAR_REPORTING' THEN 'Check meter firmware. Verify communication schedule settings. Monitor network performance.'
                WHEN 'QUALITY_BELOW_THRESHOLD' THEN 'Comprehensive meter diagnostic required. Review all quality parameters.'
                ELSE 'Continue normal monitoring'
            END as RecommendedActions,
            
            -- Estimated impact
            CASE 
                WHEN qa.QualityStatus IN ('COMMUNICATION_FAILURE', 'DATA_QUALITY_ISSUE') THEN 'High - Billing accuracy affected'
                WHEN qa.QualityStatus IN ('INVALID_READINGS', 'ANOMALOUS_CONSUMPTION') THEN 'Medium - Revenue protection concern'
                WHEN qa.QualityStatus IN ('COMMUNICATION_GAP', 'IRREGULAR_REPORTING') THEN 'Low - Operational efficiency impact'
                ELSE 'None'
            END as EstimatedImpact
        FROM QualityAssessment qa
    )
    SELECT 
        ir.MeterID,
        ir.CustomerID,
        ir.CustomerName,
        ir.ServiceAddress,
        ir.QualityStatus,
        ir.IssuePriority,
        ir.IssueDescription,
        ir.RecommendedActions,
        ir.EstimatedImpact,
        ir.OverallQualityScore,
        ir.DataAvailability,
        ir.DataValidity,
        ir.ExpectedReadings,
        ir.ActualReadings,
        ir.ValidReadings,
        ir.EstimatedReadings,
        ir.InvalidReadings,
        ir.MissingReadings,
        ir.NegativeReadings,
        ir.ExcessiveReadings,
        ir.LastReading,
        CAST(ir.AvgReadingInterval AS DECIMAL(5,1)) as AvgReadingIntervalMinutes,
        GETDATE() as AssessmentTimestamp
    FROM IssueReporting ir
    WHERE ir.QualityStatus != 'NORMAL'
    ORDER BY ir.IssuePriority, ir.OverallQualityScore;
    
    -- Log quality issues for trending
    INSERT INTO Energy.Meter_Quality_Log (
        MeterID, QualityScore, DataAvailability, DataValidity, 
        IssueType, IssuePriority, LogTimestamp
    )
    SELECT 
        ir.MeterID,
        ir.OverallQualityScore,
        ir.DataAvailability,
        ir.DataValidity,
        ir.QualityStatus,
        ir.IssuePriority,
        GETDATE()
    FROM IssueReporting ir
    WHERE ir.QualityStatus != 'NORMAL';
END
GO

-- Demand Forecasting Accuracy Monitoring
CREATE PROCEDURE Energy.sp_MonitorForecastAccuracy
    @ForecastHorizonHours INT = 24,
    @AccuracyThreshold DECIMAL(5,2) = 85.0
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Monitor demand forecasting accuracy and model performance
    WITH ForecastAccuracy AS (
        SELECT 
            df.ForecastID,
            df.ForecastDate,
            df.ForecastHorizon,
            df.ForecastMethod,
            df.Region,
            df.ForecastedDemand,
            ad.ActualDemand,
            -- Calculate accuracy metrics
            ABS(df.ForecastedDemand - ad.ActualDemand) as AbsoluteError,
            ABS(df.ForecastedDemand - ad.ActualDemand) / NULLIF(ad.ActualDemand, 0) * 100 as PercentageError,
            POWER(df.ForecastedDemand - ad.ActualDemand, 2) as SquaredError,
            -- Bias calculation
            df.ForecastedDemand - ad.ActualDemand as ForecastBias,
            -- Accuracy percentage
            100 - (ABS(df.ForecastedDemand - ad.ActualDemand) / NULLIF(ad.ActualDemand, 0) * 100) as AccuracyPercentage
        FROM Energy.Demand_Forecasts df
        INNER JOIN Energy.Actual_Demand ad ON df.ForecastDate = ad.DemandDate 
            AND df.Region = ad.Region
        WHERE df.ForecastDate >= DATEADD(HOUR, -@ForecastHorizonHours, GETDATE())
          AND df.ForecastDate <= GETDATE()
          AND ad.ActualDemand IS NOT NULL
    ),
    AccuracyAnalysis AS (
        SELECT 
            fa.ForecastMethod,
            fa.Region,
            COUNT(*) as TotalForecasts,
            -- Accuracy metrics
            AVG(fa.AccuracyPercentage) as AvgAccuracy,
            AVG(fa.PercentageError) as MAPE, -- Mean Absolute Percentage Error
            SQRT(AVG(fa.SquaredError)) as RMSE, -- Root Mean Square Error
            AVG(fa.ForecastBias) as MeanBias,
            STDEV(fa.ForecastBias) as BiasStdDev,
            -- Performance classification
            COUNT(CASE WHEN fa.AccuracyPercentage >= 95 THEN 1 END) as ExcellentForecasts,
            COUNT(CASE WHEN fa.AccuracyPercentage >= 90 THEN 1 END) as GoodForecasts,
            COUNT(CASE WHEN fa.AccuracyPercentage >= 80 THEN 1 END) as AcceptableForecasts,
            COUNT(CASE WHEN fa.AccuracyPercentage < 80 THEN 1 END) as PoorForecasts,
            -- Trend analysis
            MIN(fa.ForecastDate) as FirstForecast,
            MAX(fa.ForecastDate) as LastForecast
        FROM ForecastAccuracy fa
        GROUP BY fa.ForecastMethod, fa.Region
    ),
    PerformanceAssessment AS (
        SELECT 
            aa.*,
            -- Overall performance rating
            CASE 
                WHEN aa.AvgAccuracy >= 95 THEN 'EXCELLENT'
                WHEN aa.AvgAccuracy >= 90 THEN 'GOOD'
                WHEN aa.AvgAccuracy >= @AccuracyThreshold THEN 'ACCEPTABLE'
                WHEN aa.AvgAccuracy >= 70 THEN 'POOR'
                ELSE 'UNACCEPTABLE'
            END as PerformanceRating,
            
            -- Issue identification
            CASE 
                WHEN aa.AvgAccuracy < @AccuracyThreshold THEN 'LOW_ACCURACY'
                WHEN ABS(aa.MeanBias) > 50 THEN 'SYSTEMATIC_BIAS'
                WHEN aa.BiasStdDev > 100 THEN 'HIGH_VARIABILITY'
                WHEN aa.PoorForecasts > aa.TotalForecasts * 0.2 THEN 'FREQUENT_POOR_FORECASTS'
                ELSE 'NORMAL'
            END as IssueType,
            
            -- Priority level
            CASE 
                WHEN aa.AvgAccuracy < 70 THEN 1 -- Critical
                WHEN aa.AvgAccuracy < @AccuracyThreshold THEN 2 -- High
                WHEN ABS(aa.MeanBias) > 50 OR aa.BiasStdDev > 100 THEN 3 -- Medium
                ELSE 4 -- Low
            END as IssuePriority
        FROM AccuracyAnalysis aa
    ),
    RecommendationEngine AS (
        SELECT 
            pa.*,
            -- Generate recommendations
            CASE pa.IssueType
                WHEN 'LOW_ACCURACY' THEN 'Model recalibration required. Consider alternative forecasting methods or additional input variables.'
                WHEN 'SYSTEMATIC_BIAS' THEN 'Systematic bias detected (' + CAST(CAST(pa.MeanBias AS DECIMAL(8,1)) AS NVARCHAR(20)) + ' MW). Review model parameters and historical data.'
                WHEN 'HIGH_VARIABILITY' THEN 'High forecast variability detected. Investigate data quality and model stability.'
                WHEN 'FREQUENT_POOR_FORECASTS' THEN 'Frequent poor forecasts (' + CAST(pa.PoorForecasts AS NVARCHAR(10)) + '/' + CAST(pa.TotalForecasts AS NVARCHAR(10)) + '). Comprehensive model review needed.'
                ELSE 'Model performing within acceptable parameters. Continue monitoring.'
            END as Recommendations,
            
            -- Specific actions
            CASE 
                WHEN pa.AvgAccuracy < 70 THEN 'IMMEDIATE: Replace or retrain forecasting model'
                WHEN pa.AvgAccuracy < @AccuracyThreshold THEN 'HIGH: Review model parameters and input data quality'
                WHEN ABS(pa.MeanBias) > 50 THEN 'MEDIUM: Adjust model bias correction factors'
                WHEN pa.BiasStdDev > 100 THEN 'MEDIUM: Investigate forecast variability causes'
                ELSE 'LOW: Continue routine monitoring and maintenance'
            END as RecommendedActions
        FROM PerformanceAssessment pa
    )
    SELECT 
        re.ForecastMethod,
        re.Region,
        re.PerformanceRating,
        re.IssueType,
        re.IssuePriority,
        re.Recommendations,
        re.RecommendedActions,
        CAST(re.AvgAccuracy AS DECIMAL(5,2)) as AvgAccuracyPercent,
        CAST(re.MAPE AS DECIMAL(5,2)) as MeanAbsolutePercentageError,
        CAST(re.RMSE AS DECIMAL(8,2)) as RootMeanSquareError,
        CAST(re.MeanBias AS DECIMAL(8,2)) as MeanBiasMW,
        CAST(re.BiasStdDev AS DECIMAL(8,2)) as BiasStandardDeviation,
        re.TotalForecasts,
        re.ExcellentForecasts,
        re.GoodForecasts,
        re.AcceptableForecasts,
        re.PoorForecasts,
        CAST(re.ExcellentForecasts * 100.0 / re.TotalForecasts AS DECIMAL(5,1)) as ExcellentForecastPercent,
        CAST(re.PoorForecasts * 100.0 / re.TotalForecasts AS DECIMAL(5,1)) as PoorForecastPercent,
        re.FirstForecast,
        re.LastForecast,
        GETDATE() as AssessmentTimestamp
    FROM RecommendationEngine re
    WHERE re.IssueType != 'NORMAL' OR re.IssuePriority <= 3
    ORDER BY re.IssuePriority, re.AvgAccuracy;
    
    -- Log forecast performance for trending
    INSERT INTO Energy.Forecast_Performance_Log (
        ForecastMethod, Region, AvgAccuracy, MAPE, RMSE, MeanBias, 
        PerformanceRating, IssueType, LogTimestamp
    )
    SELECT 
        re.ForecastMethod,
        re.Region,
        re.AvgAccuracy,
        re.MAPE,
        re.RMSE,
        re.MeanBias,
        re.PerformanceRating,
        re.IssueType,
        GETDATE()
    FROM RecommendationEngine re;
END
GO

PRINT 'Energy & Utilities monitoring procedures created successfully!';