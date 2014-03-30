-- =============================================
-- Energy Utilities Analytics - Summary and Reporting Tables
-- =============================================

USE EnergyUtilitiesDW;
GO

-- Create summary schema if it doesn't exist
IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = 'summary')
    EXEC('CREATE SCHEMA summary');
GO

-- Create reports schema if it doesn't exist
IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = 'reports')
    EXEC('CREATE SCHEMA reports');
GO

-- Create log schema if it doesn't exist
IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = 'log')
    EXEC('CREATE SCHEMA log');
GO

-- =============================================
-- Summary Tables
-- =============================================

-- Grid Performance Daily Summary
CREATE TABLE [summary].[GridPerformanceDaily] (
    [SummaryID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [SubstationID] NVARCHAR(50) NOT NULL,
    [ReportDate] DATE NOT NULL,
    [TotalReadings] INT NOT NULL,
    [AvgLoadFactor] DECIMAL(5,3) NULL,
    [MaxLoadFactor] DECIMAL(5,3) NULL,
    [AvgPowerFactor] DECIMAL(5,3) NULL,
    [AlarmCount] INT NULL,
    [AvgTemperature] DECIMAL(5,2) NULL,
    [LoadStatus] NVARCHAR(20) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE(),
    [ModifiedDate] DATETIME2(3) DEFAULT GETDATE(),
    UNIQUE (SubstationID, ReportDate)
);

-- Model Performance Summary
CREATE TABLE [summary].[ModelPerformance] (
    [PerformanceID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [ModelVersion] NVARCHAR(50) NOT NULL UNIQUE,
    [TotalForecasts] INT NOT NULL,
    [MAPE] DECIMAL(8,4) NULL, -- Mean Absolute Percentage Error
    [RMSE] DECIMAL(12,6) NULL, -- Root Mean Square Error
    [MAE] DECIMAL(12,6) NULL, -- Mean Absolute Error
    [AccuracyScore] DECIMAL(5,2) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE(),
    [ModifiedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- Optimization Effectiveness Summary
CREATE TABLE [summary].[OptimizationEffectiveness] (
    [EffectivenessID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [OptimizationID] NVARCHAR(50) NOT NULL UNIQUE,
    [ExecutionTime] DECIMAL(8,3) NOT NULL,
    [ObjectiveValue] DECIMAL(18,6) NOT NULL,
    [TotalCommands] INT NOT NULL,
    [ExecutedCommands] INT NOT NULL,
    [AvgExecutionDelay] DECIMAL(8,2) NULL,
    [EffectivenessScore] DECIMAL(5,2) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- Customer Insights Summary
CREATE TABLE [summary].[CustomerInsights] (
    [InsightID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [CustomerID] NVARCHAR(50) NOT NULL UNIQUE,
    [AvgMonthlyUsage] DECIMAL(18,6) NULL,
    [AvgUsageTrend] DECIMAL(8,4) NULL,
    [AvgSeasonalVariance] DECIMAL(8,4) NULL,
    [AvgPaymentScore] DECIMAL(5,2) NULL,
    [MonthsAnalyzed] INT NULL,
    [CustomerSegment] NVARCHAR(100) NULL,
    [RecommendedProgram] NVARCHAR(100) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE(),
    [ModifiedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- Renewable Integration Summary
CREATE TABLE [summary].[RenewableIntegration] (
    [IntegrationID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [ReportYear] INT NOT NULL,
    [ReportMonth] INT NOT NULL,
    [RenewablePercent] DECIMAL(5,3) NOT NULL,
    [SolarPercent] DECIMAL(5,3) NULL,
    [WindPercent] DECIMAL(5,3) NULL,
    [HydroPercent] DECIMAL(5,3) NULL,
    [TotalRenewableGeneration_MW] DECIMAL(18,6) NULL,
    [TotalGeneration_MW] DECIMAL(18,6) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE(),
    [ModifiedDate] DATETIME2(3) DEFAULT GETDATE(),
    UNIQUE (ReportYear, ReportMonth)
);

-- Energy Consumption Summary by Customer Type
CREATE TABLE [summary].[EnergyConsumptionByType] (
    [ConsumptionID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [ReportDate] DATE NOT NULL,
    [CustomerType] NVARCHAR(50) NOT NULL,
    [TotalCustomers] INT NOT NULL,
    [TotalConsumption_KWH] DECIMAL(18,6) NOT NULL,
    [AvgConsumption_KWH] DECIMAL(18,6) NOT NULL,
    [PeakDemand_KW] DECIMAL(18,6) NULL,
    [TotalRevenue] DECIMAL(18,2) NULL,
    [AvgRevenue] DECIMAL(18,2) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE(),
    UNIQUE (ReportDate, CustomerType)
);

-- Market Price Analysis Summary
CREATE TABLE [summary].[MarketPriceAnalysis] (
    [AnalysisID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [ReportDate] DATE NOT NULL,
    [MarketRegion] NVARCHAR(50) NOT NULL,
    [AvgLMP_Price] DECIMAL(10,4) NOT NULL,
    [MinLMP_Price] DECIMAL(10,4) NOT NULL,
    [MaxLMP_Price] DECIMAL(10,4) NOT NULL,
    [PriceVolatility] DECIMAL(8,4) NULL,
    [HighPriceHours] INT NULL,
    [TotalDemand_MW] DECIMAL(18,6) NULL,
    [TotalSupply_MW] DECIMAL(18,6) NULL,
    [AvgSupplyDemandRatio] DECIMAL(8,4) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE(),
    UNIQUE (ReportDate, MarketRegion)
);

-- Weather Impact Analysis
CREATE TABLE [summary].[WeatherImpactAnalysis] (
    [ImpactID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [ReportDate] DATE NOT NULL,
    [AvgTemperature] DECIMAL(5,2) NOT NULL,
    [TotalCoolingDegreeDays] DECIMAL(8,2) NULL,
    [TotalHeatingDegreeDays] DECIMAL(8,2) NULL,
    [AvgSolarIrradiance] DECIMAL(8,3) NULL,
    [AvgWindSpeed] DECIMAL(5,2) NULL,
    [TotalEnergyDemand_MW] DECIMAL(18,6) NULL,
    [WeatherAdjustedDemand_MW] DECIMAL(18,6) NULL,
    [TemperatureDemandCorrelation] DECIMAL(5,3) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE(),
    UNIQUE (ReportDate)
);

-- =============================================
-- Reporting Tables
-- =============================================

-- ESG Reports
CREATE TABLE [reports].[ESGReports] (
    [ReportID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [ReportingPeriod] NVARCHAR(50) NOT NULL,
    [PeriodStart] DATE NOT NULL,
    [PeriodEnd] DATE NOT NULL,
    [TotalEnergyGeneration] DECIMAL(18,6) NOT NULL,
    [TotalCO2Emissions] DECIMAL(18,6) NOT NULL,
    [AvgRenewablePercent] DECIMAL(5,3) NOT NULL,
    [SustainabilityScore] INT NULL,
    [ESGRating] NVARCHAR(10) NULL,
    [EnvironmentalImpactScore] INT NULL,
    [SocialImpactScore] INT NULL,
    [GovernanceScore] INT NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- Regulatory Reports
CREATE TABLE [reports].[RegulatoryReports] (
    [ReportID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [ReportType] NVARCHAR(100) NOT NULL,
    [ReportingPeriod] DATE NOT NULL,
    [SubmissionDate] DATE NULL,
    [RegulatoryBody] NVARCHAR(100) NOT NULL,
    [ComplianceStatus] NVARCHAR(50) NOT NULL,
    [TotalEmissions_CO2] DECIMAL(18,6) NULL,
    [RenewableEnergyPercent] DECIMAL(5,3) NULL,
    [EnergyEfficiencyRating] DECIMAL(5,2) NULL,
    [GridReliabilityScore] DECIMAL(5,2) NULL,
    [CustomerSatisfactionScore] DECIMAL(5,2) NULL,
    [SafetyIncidents] INT NULL,
    [EnvironmentalViolations] INT NULL,
    [RegulatoryFines] DECIMAL(18,2) NULL,
    [ComplianceCertifications] NVARCHAR(500) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- Executive Dashboard Metrics
CREATE TABLE [reports].[ExecutiveDashboard] (
    [DashboardID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [ReportDate] DATE NOT NULL UNIQUE,
    [TotalCustomers] INT NOT NULL,
    [TotalEnergyDelivered_MWH] DECIMAL(18,6) NOT NULL,
    [PeakDemand_MW] DECIMAL(12,3) NOT NULL,
    [SystemReliability_Percent] DECIMAL(5,2) NOT NULL,
    [RenewableGeneration_Percent] DECIMAL(5,2) NOT NULL,
    [CustomerSatisfactionScore] DECIMAL(5,2) NULL,
    [OperationalEfficiency_Percent] DECIMAL(5,2) NULL,
    [FinancialPerformance_Score] DECIMAL(5,2) NULL,
    [SafetyMetric_Score] DECIMAL(5,2) NULL,
    [EnvironmentalImpact_Score] DECIMAL(5,2) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- =============================================
-- Logging Tables
-- =============================================

-- Processing Log
CREATE TABLE [log].[ProcessingLog] (
    [LogID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [ProcessName] NVARCHAR(100) NOT NULL,
    [ExecutionMode] NVARCHAR(50) NULL,
    [ProcessingDate] DATETIME2(3) NULL,
    [StartTime] DATETIME2(3) NOT NULL,
    [EndTime] DATETIME2(3) NULL,
    [Status] NVARCHAR(20) NOT NULL,
    [RecordsProcessed] BIGINT NULL,
    [ErrorMessage] NVARCHAR(4000) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- Error Log
CREATE TABLE [log].[ErrorLog] (
    [ErrorID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [ProcessName] NVARCHAR(100) NOT NULL,
    [ErrorMessage] NVARCHAR(4000) NOT NULL,
    [ErrorSeverity] INT NULL,
    [ErrorState] INT NULL,
    [ErrorTime] DATETIME2(3) NOT NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- Data Quality Log
CREATE TABLE [log].[DataQualityLog] (
    [QualityID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [TableName] NVARCHAR(100) NOT NULL,
    [QualityCheck] NVARCHAR(100) NOT NULL,
    [CheckResult] NVARCHAR(20) NOT NULL,
    [RecordsChecked] BIGINT NULL,
    [RecordsFailed] BIGINT NULL,
    [FailureRate] DECIMAL(5,2) NULL,
    [CheckDetails] NVARCHAR(1000) NULL,
    [CheckDate] DATETIME2(3) NOT NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- =============================================
-- Indexes for Performance
-- =============================================

-- Summary table indexes
CREATE INDEX IX_GridPerformanceDaily_Date ON [summary].[GridPerformanceDaily] ([ReportDate]);
CREATE INDEX IX_GridPerformanceDaily_Substation ON [summary].[GridPerformanceDaily] ([SubstationID]);

CREATE INDEX IX_CustomerInsights_Segment ON [summary].[CustomerInsights] ([CustomerSegment]);
CREATE INDEX IX_CustomerInsights_Program ON [summary].[CustomerInsights] ([RecommendedProgram]);

CREATE INDEX IX_RenewableIntegration_Period ON [summary].[RenewableIntegration] ([ReportYear], [ReportMonth]);

CREATE INDEX IX_EnergyConsumptionByType_Date ON [summary].[EnergyConsumptionByType] ([ReportDate]);
CREATE INDEX IX_EnergyConsumptionByType_Type ON [summary].[EnergyConsumptionByType] ([CustomerType]);

CREATE INDEX IX_MarketPriceAnalysis_Date ON [summary].[MarketPriceAnalysis] ([ReportDate]);
CREATE INDEX IX_MarketPriceAnalysis_Region ON [summary].[MarketPriceAnalysis] ([MarketRegion]);

-- Reporting table indexes
CREATE INDEX IX_ESGReports_Period ON [reports].[ESGReports] ([PeriodStart], [PeriodEnd]);
CREATE INDEX IX_ESGReports_Rating ON [reports].[ESGReports] ([ESGRating]);

CREATE INDEX IX_RegulatoryReports_Type ON [reports].[RegulatoryReports] ([ReportType]);
CREATE INDEX IX_RegulatoryReports_Period ON [reports].[RegulatoryReports] ([ReportingPeriod]);
CREATE INDEX IX_RegulatoryReports_Status ON [reports].[RegulatoryReports] ([ComplianceStatus]);

CREATE INDEX IX_ExecutiveDashboard_Date ON [reports].[ExecutiveDashboard] ([ReportDate]);

-- Logging table indexes
CREATE INDEX IX_ProcessingLog_Process ON [log].[ProcessingLog] ([ProcessName]);
CREATE INDEX IX_ProcessingLog_Status ON [log].[ProcessingLog] ([Status]);
CREATE INDEX IX_ProcessingLog_StartTime ON [log].[ProcessingLog] ([StartTime]);

CREATE INDEX IX_ErrorLog_Process ON [log].[ErrorLog] ([ProcessName]);
CREATE INDEX IX_ErrorLog_Time ON [log].[ErrorLog] ([ErrorTime]);

CREATE INDEX IX_DataQualityLog_Table ON [log].[DataQualityLog] ([TableName]);
CREATE INDEX IX_DataQualityLog_Check ON [log].[DataQualityLog] ([QualityCheck]);
CREATE INDEX IX_DataQualityLog_Date ON [log].[DataQualityLog] ([CheckDate]);

-- =============================================
-- Views for Reporting
-- =============================================

-- Real-time Grid Status View
CREATE OR ALTER VIEW [reports].[vw_RealTimeGridStatus]
AS
SELECT 
    g.SubstationID,
    g.DeviceID,
    g.DeviceType,
    g.Timestamp,
    g.LoadFactor,
    g.PowerFactor,
    g.Temperature,
    g.Status,
    g.AlarmLevel,
    CASE 
        WHEN g.LoadFactor > 0.95 THEN 'CRITICAL'
        WHEN g.LoadFactor > 0.85 THEN 'HIGH'
        WHEN g.LoadFactor < 0.3 THEN 'LOW'
        ELSE 'NORMAL'
    END as LoadStatus,
    ROW_NUMBER() OVER (PARTITION BY g.SubstationID, g.DeviceID ORDER BY g.Timestamp DESC) as rn
FROM [fact].[GridOperations] g
WHERE g.Timestamp >= DATEADD(HOUR, -1, GETDATE());
GO

-- Customer Usage Trends View
CREATE OR ALTER VIEW [reports].[vw_CustomerUsageTrends]
AS
SELECT 
    ca.CustomerID,
    d.CustomerType,
    d.RateClass,
    ca.AnalysisDate,
    ca.KWH_Usage,
    ca.UsageTrend,
    ca.SeasonalVariance,
    ca.PaymentScore,
    ca.EfficiencyRating,
    ca.ConservationEligible,
    ci.CustomerSegment,
    ci.RecommendedProgram
FROM [fact].[CustomerAnalytics] ca
LEFT JOIN [dim].[Customer] d ON ca.CustomerID = d.CustomerID
LEFT JOIN [summary].[CustomerInsights] ci ON ca.CustomerID = ci.CustomerID
WHERE ca.AnalysisDate >= DATEADD(MONTH, -12, GETDATE());
GO

-- Renewable Energy Performance View
CREATE OR ALTER VIEW [reports].[vw_RenewableEnergyPerformance]
AS
SELECT 
    'SOLAR' as EnergySource,
    s.Timestamp,
    SUM(s.ActualGeneration_MW) as ActualGeneration_MW,
    SUM(s.ForecastGeneration_MW) as ForecastGeneration_MW,
    AVG(s.CapacityFactor) as AvgCapacityFactor,
    AVG(s.Efficiency) as AvgEfficiency,
    AVG(s.Availability) as AvgAvailability
FROM [fact].[SolarGeneration] s
WHERE s.Timestamp >= DATEADD(DAY, -30, GETDATE())
GROUP BY s.Timestamp

UNION ALL

SELECT 
    'WIND' as EnergySource,
    w.Timestamp,
    SUM(w.ActualGeneration_MW) as ActualGeneration_MW,
    SUM(w.ForecastGeneration_MW) as ForecastGeneration_MW,
    AVG(w.CapacityFactor) as AvgCapacityFactor,
    AVG(w.WindEfficiency) as AvgEfficiency,
    AVG(w.Availability) as AvgAvailability
FROM [fact].[WindGeneration] w
WHERE w.Timestamp >= DATEADD(DAY, -30, GETDATE())
GROUP BY w.Timestamp;
GO

-- Market Price Analysis View
CREATE OR ALTER VIEW [reports].[vw_MarketPriceAnalysis]
AS
SELECT 
    m.MarketRegion,
    CAST(m.Timestamp AS DATE) as TradeDate,
    AVG(m.LMP_Price) as AvgLMP_Price,
    MIN(m.LMP_Price) as MinLMP_Price,
    MAX(m.LMP_Price) as MaxLMP_Price,
    STDEV(m.LMP_Price) as PriceVolatility,
    COUNT(CASE WHEN m.LMP_Price > 100 THEN 1 END) as HighPriceHours,
    SUM(m.Demand_MW) as TotalDemand_MW,
    SUM(m.Supply_MW) as TotalSupply_MW,
    AVG(m.SupplyDemandRatio) as AvgSupplyDemandRatio
FROM [fact].[MarketData] m
WHERE m.Timestamp >= DATEADD(DAY, -30, GETDATE())
GROUP BY m.MarketRegion, CAST(m.Timestamp AS DATE);
GO

PRINT 'Energy Utilities Analytics summary tables, views, and indexes created successfully.';