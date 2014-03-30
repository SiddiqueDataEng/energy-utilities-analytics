-- =====================================================
-- Energy & Utilities Analytics Platform - Database Creation Script
-- =====================================================

USE master;
GO

-- Create EnergyUtilitiesDB Database
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = 'EnergyUtilitiesDB')
BEGIN
    CREATE DATABASE EnergyUtilitiesDB
    ON (
        NAME = 'EnergyUtilitiesDB_Data',
        FILENAME = 'C:\Data\EnergyUtilitiesDB_Data.mdf',
        SIZE = 2GB,
        MAXSIZE = 50GB,
        FILEGROWTH = 500MB
    )
    LOG ON (
        NAME = 'EnergyUtilitiesDB_Log',
        FILENAME = 'C:\Data\EnergyUtilitiesDB_Log.ldf',
        SIZE = 500MB,
        MAXSIZE = 5GB,
        FILEGROWTH = 100MB
    );
END
GO

USE EnergyUtilitiesDB;
GO

-- Create Schemas
CREATE SCHEMA ENERGY;    -- Energy main schema
CREATE SCHEMA GRID;      -- Grid operations schema
CREATE SCHEMA CUSTOMER;  -- Customer data schema
CREATE SCHEMA FORECAST;  -- Forecasting schema
CREATE SCHEMA SUSTAIN;   -- Sustainability schema
CREATE SCHEMA STG;       -- Staging schema
CREATE SCHEMA LOG;       -- Logging schema
GO

-- =====================================================
-- Smart Meter and Energy Data Tables
-- =====================================================

-- Smart Meter Readings
CREATE TABLE ENERGY.Smart_Meter_Readings (
    ReadingID BIGINT IDENTITY(1,1) PRIMARY KEY,
    MeterID NVARCHAR(100) NOT NULL,
    CustomerID BIGINT,
    ReadingTimestamp DATETIME2 NOT NULL,
    EnergyConsumption DECIMAL(15,6),
    EnergyGeneration DECIMAL(15,6),
    Voltage DECIMAL(8,4),
    Current DECIMAL(8,4),
    PowerFactor DECIMAL(5,4),
    Frequency DECIMAL(6,4),
    Temperature DECIMAL(6,2),
    TariffRate DECIMAL(10,6),
    TotalCost DECIMAL(15,2),
    QualityFlag NVARCHAR(10),
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    INDEX IX_Smart_Meter_Readings_MeterID_Timestamp NONCLUSTERED (MeterID, ReadingTimestamp),
    INDEX IX_Smart_Meter_Readings_CustomerID NONCLUSTERED (CustomerID),
    INDEX IX_Smart_Meter_Readings_Timestamp NONCLUSTERED (ReadingTimestamp)
);

-- Energy Customers
CREATE TABLE CUSTOMER.Energy_Customers (
    CustomerID BIGINT IDENTITY(1,1) PRIMARY KEY,
    CustomerNumber NVARCHAR(50) NOT NULL UNIQUE,
    CustomerName NVARCHAR(255),
    CustomerType NVARCHAR(50),
    ServiceAddress NVARCHAR(500),
    City NVARCHAR(100),
    State NVARCHAR(50),
    ZipCode NVARCHAR(20),
    ServiceClass NVARCHAR(50),
    RateSchedule NVARCHAR(50),
    ConnectionDate DATE,
    AccountStatus NVARCHAR(50),
    MonthlyBudget DECIMAL(15,2),
    AverageMonthlyUsage DECIMAL(15,6),
    PeakDemand DECIMAL(15,6),
    IsGreenEnergyCustomer BIT DEFAULT 0,
    SolarInstalled BIT DEFAULT 0,
    EVChargerInstalled BIT DEFAULT 0,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    ModifiedDate DATETIME2 DEFAULT GETDATE(),
    IsActive BIT DEFAULT 1
);

-- Energy Generation Sources
CREATE TABLE ENERGY.Generation_Sources (
    SourceID BIGINT IDENTITY(1,1) PRIMARY KEY,
    SourceCode NVARCHAR(50) NOT NULL UNIQUE,
    SourceName NVARCHAR(255),
    SourceType NVARCHAR(100),
    FuelType NVARCHAR(100),
    Capacity DECIMAL(15,6),
    Location NVARCHAR(255),
    Latitude DECIMAL(10,8),
    Longitude DECIMAL(11,8),
    CommissionDate DATE,
    EfficiencyRating DECIMAL(5,2),
    CarbonEmissionFactor DECIMAL(10,6),
    OperationalStatus NVARCHAR(50),
    IsRenewable BIT DEFAULT 0,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    ModifiedDate DATETIME2 DEFAULT GETDATE(),
    IsActive BIT DEFAULT 1
);

-- Energy Generation Data
CREATE TABLE ENERGY.Generation_Data (
    GenerationID BIGINT IDENTITY(1,1) PRIMARY KEY,
    SourceID BIGINT NOT NULL,
    GenerationTimestamp DATETIME2 NOT NULL,
    EnergyGenerated DECIMAL(15,6),
    Capacity DECIMAL(15,6),
    CapacityFactor AS (CASE WHEN Capacity > 0 THEN (EnergyGenerated / Capacity) * 100 ELSE 0 END),
    FuelConsumption DECIMAL(15,6),
    CarbonEmissions DECIMAL(15,6),
    OperatingCost DECIMAL(15,2),
    MaintenanceFlag BIT DEFAULT 0,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (SourceID) REFERENCES ENERGY.Generation_Sources(SourceID),
    INDEX IX_Generation_Data_SourceID_Timestamp NONCLUSTERED (SourceID, GenerationTimestamp),
    INDEX IX_Generation_Data_Timestamp NONCLUSTERED (GenerationTimestamp)
);

-- =====================================================
-- Grid Operations Tables
-- =====================================================

-- Grid Infrastructure
CREATE TABLE GRID.Infrastructure (
    InfrastructureID BIGINT IDENTITY(1,1) PRIMARY KEY,
    AssetID NVARCHAR(100) NOT NULL UNIQUE,
    AssetName NVARCHAR(255),
    AssetType NVARCHAR(100),
    AssetCategory NVARCHAR(100),
    Location NVARCHAR(255),
    Latitude DECIMAL(10,8),
    Longitude DECIMAL(11,8),
    InstallationDate DATE,
    Capacity DECIMAL(15,6),
    Voltage DECIMAL(10,4),
    Manufacturer NVARCHAR(255),
    Model NVARCHAR(255),
    SerialNumber NVARCHAR(100),
    MaintenanceSchedule NVARCHAR(100),
    LastMaintenanceDate DATE,
    NextMaintenanceDate DATE,
    OperationalStatus NVARCHAR(50),
    CriticalityLevel NVARCHAR(50),
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    ModifiedDate DATETIME2 DEFAULT GETDATE(),
    IsActive BIT DEFAULT 1
);

-- Grid Performance Metrics
CREATE TABLE GRID.Performance_Metrics (
    MetricID BIGINT IDENTITY(1,1) PRIMARY KEY,
    InfrastructureID BIGINT NOT NULL,
    MetricTimestamp DATETIME2 NOT NULL,
    Load DECIMAL(15,6),
    Voltage DECIMAL(10,4),
    Current DECIMAL(10,4),
    PowerFactor DECIMAL(5,4),
    Frequency DECIMAL(6,4),
    Temperature DECIMAL(6,2),
    Efficiency DECIMAL(5,2),
    Reliability DECIMAL(5,2),
    AvailabilityPercentage DECIMAL(5,2),
    OutageMinutes INT,
    MaintenanceFlag BIT DEFAULT 0,
    AlertFlag BIT DEFAULT 0,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (InfrastructureID) REFERENCES GRID.Infrastructure(InfrastructureID),
    INDEX IX_Performance_Metrics_InfrastructureID_Timestamp NONCLUSTERED (InfrastructureID, MetricTimestamp),
    INDEX IX_Performance_Metrics_Timestamp NONCLUSTERED (MetricTimestamp)
);

-- Grid Outages
CREATE TABLE GRID.Outages (
    OutageID BIGINT IDENTITY(1,1) PRIMARY KEY,
    OutageNumber NVARCHAR(100) NOT NULL UNIQUE,
    InfrastructureID BIGINT,
    OutageType NVARCHAR(100),
    OutageCause NVARCHAR(255),
    StartTimestamp DATETIME2,
    EndTimestamp DATETIME2,
    Duration AS (DATEDIFF(MINUTE, StartTimestamp, EndTimestamp)),
    CustomersAffected INT,
    EnergyNotServed DECIMAL(15,6),
    RestorationPriority NVARCHAR(50),
    OutageStatus NVARCHAR(50),
    WeatherRelated BIT DEFAULT 0,
    PlannedOutage BIT DEFAULT 0,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (InfrastructureID) REFERENCES GRID.Infrastructure(InfrastructureID)
);

-- =====================================================
-- Demand Forecasting Tables
-- =====================================================

-- Weather Data
CREATE TABLE FORECAST.Weather_Data (
    WeatherID BIGINT IDENTITY(1,1) PRIMARY KEY,
    LocationID NVARCHAR(100),
    WeatherTimestamp DATETIME2,
    Temperature DECIMAL(6,2),
    Humidity DECIMAL(5,2),
    WindSpeed DECIMAL(6,2),
    WindDirection DECIMAL(6,2),
    SolarIrradiance DECIMAL(10,4),
    CloudCover DECIMAL(5,2),
    Precipitation DECIMAL(6,2),
    Pressure DECIMAL(8,2),
    WeatherCondition NVARCHAR(100),
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    INDEX IX_Weather_Data_Location_Timestamp NONCLUSTERED (LocationID, WeatherTimestamp),
    INDEX IX_Weather_Data_Timestamp NONCLUSTERED (WeatherTimestamp)
);

-- Energy Demand Forecast
CREATE TABLE FORECAST.Energy_Demand_Forecast (
    ForecastID BIGINT IDENTITY(1,1) PRIMARY KEY,
    ForecastTimestamp DATETIME2,
    ForecastHorizon NVARCHAR(50),
    Region NVARCHAR(100),
    ForecastedDemand DECIMAL(15,6),
    ForecastMethod NVARCHAR(100),
    ConfidenceLevel DECIMAL(5,2),
    ActualDemand DECIMAL(15,6),
    ForecastError AS (ActualDemand - ForecastedDemand),
    AbsolutePercentageError AS (CASE WHEN ActualDemand > 0 THEN ABS(ActualDemand - ForecastedDemand) / ActualDemand * 100 ELSE 0 END),
    WeatherAdjusted BIT DEFAULT 0,
    SeasonalAdjusted BIT DEFAULT 0,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    INDEX IX_Energy_Demand_Forecast_Timestamp NONCLUSTERED (ForecastTimestamp),
    INDEX IX_Energy_Demand_Forecast_Region NONCLUSTERED (Region)
);

-- Load Profiles
CREATE TABLE FORECAST.Load_Profiles (
    ProfileID BIGINT IDENTITY(1,1) PRIMARY KEY,
    CustomerSegment NVARCHAR(100),
    ProfileType NVARCHAR(50),
    TimeOfDay TIME,
    DayOfWeek NVARCHAR(20),
    Month INT,
    Season NVARCHAR(20),
    AverageLoad DECIMAL(15,6),
    PeakLoad DECIMAL(15,6),
    LoadFactor DECIMAL(5,2),
    DiversityFactor DECIMAL(5,2),
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    ModifiedDate DATETIME2 DEFAULT GETDATE()
);

-- =====================================================
-- Sustainability and Environmental Tables
-- =====================================================

-- Carbon Emissions
CREATE TABLE SUSTAIN.Carbon_Emissions (
    EmissionID BIGINT IDENTITY(1,1) PRIMARY KEY,
    SourceID BIGINT,
    EmissionTimestamp DATETIME2,
    CO2Emissions DECIMAL(15,6),
    NOxEmissions DECIMAL(15,6),
    SO2Emissions DECIMAL(15,6),
    PM25Emissions DECIMAL(15,6),
    PM10Emissions DECIMAL(15,6),
    EmissionFactor DECIMAL(10,6),
    FuelType NVARCHAR(100),
    EnergyGenerated DECIMAL(15,6),
    EmissionIntensity AS (CASE WHEN EnergyGenerated > 0 THEN CO2Emissions / EnergyGenerated ELSE 0 END),
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (SourceID) REFERENCES ENERGY.Generation_Sources(SourceID),
    INDEX IX_Carbon_Emissions_SourceID_Timestamp NONCLUSTERED (SourceID, EmissionTimestamp),
    INDEX IX_Carbon_Emissions_Timestamp NONCLUSTERED (EmissionTimestamp)
);

-- Renewable Energy Credits
CREATE TABLE SUSTAIN.Renewable_Energy_Credits (
    RECID BIGINT IDENTITY(1,1) PRIMARY KEY,
    CertificateNumber NVARCHAR(100) NOT NULL UNIQUE,
    SourceID BIGINT NOT NULL,
    GenerationDate DATE,
    EnergyAmount DECIMAL(15,6),
    CertificateType NVARCHAR(100),
    VintageYear INT,
    IssueDate DATE,
    ExpirationDate DATE,
    Status NVARCHAR(50),
    RetiredDate DATE,
    RetiredBy NVARCHAR(255),
    MarketValue DECIMAL(15,2),
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (SourceID) REFERENCES ENERGY.Generation_Sources(SourceID)
);

-- Energy Efficiency Programs
CREATE TABLE SUSTAIN.Energy_Efficiency_Programs (
    ProgramID BIGINT IDENTITY(1,1) PRIMARY KEY,
    ProgramCode NVARCHAR(50) NOT NULL UNIQUE,
    ProgramName NVARCHAR(255),
    ProgramType NVARCHAR(100),
    StartDate DATE,
    EndDate DATE,
    TargetSavings DECIMAL(15,6),
    ActualSavings DECIMAL(15,6),
    ParticipantCount INT,
    IncentiveAmount DECIMAL(15,2),
    ProgramCost DECIMAL(15,2),
    CostEffectiveness AS (CASE WHEN ProgramCost > 0 THEN ActualSavings / ProgramCost ELSE 0 END),
    ProgramStatus NVARCHAR(50),
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    ModifiedDate DATETIME2 DEFAULT GETDATE()
);

-- =====================================================
-- Staging Tables
-- =====================================================

-- Smart Meter Staging
CREATE TABLE STG.Smart_Meter_Raw (
    MeterID NVARCHAR(100),
    ReadingTimestamp DATETIME2,
    EnergyConsumption DECIMAL(15,6),
    EnergyGeneration DECIMAL(15,6),
    Voltage DECIMAL(8,4),
    Current DECIMAL(8,4),
    PowerFactor DECIMAL(5,4),
    LoadDate DATETIME2 DEFAULT GETDATE(),
    BatchID NVARCHAR(100)
);

-- Grid Operations Staging
CREATE TABLE STG.Grid_Operations_Raw (
    AssetID NVARCHAR(100),
    MetricTimestamp DATETIME2,
    Load DECIMAL(15,6),
    Voltage DECIMAL(10,4),
    Current DECIMAL(10,4),
    Temperature DECIMAL(6,2),
    Status NVARCHAR(50),
    LoadDate DATETIME2 DEFAULT GETDATE(),
    BatchID NVARCHAR(100)
);

-- Weather Data Staging
CREATE TABLE STG.Weather_Raw (
    LocationID NVARCHAR(100),
    WeatherTimestamp DATETIME2,
    Temperature DECIMAL(6,2),
    Humidity DECIMAL(5,2),
    WindSpeed DECIMAL(6,2),
    SolarIrradiance DECIMAL(10,4),
    LoadDate DATETIME2 DEFAULT GETDATE(),
    BatchID NVARCHAR(100)
);

-- =====================================================
-- Logging Tables
-- =====================================================

-- ETL Execution Log
CREATE TABLE LOG.ETL_Execution_Log (
    LogID BIGINT IDENTITY(1,1) PRIMARY KEY,
    PackageName NVARCHAR(255),
    ExecutionID UNIQUEIDENTIFIER,
    StartTime DATETIME2,
    EndTime DATETIME2,
    Duration AS DATEDIFF(SECOND, StartTime, EndTime),
    Status NVARCHAR(50),
    RecordsProcessed BIGINT,
    RecordsInserted BIGINT,
    RecordsUpdated BIGINT,
    RecordsDeleted BIGINT,
    ErrorMessage NVARCHAR(MAX),
    CreatedDate DATETIME2 DEFAULT GETDATE()
);

-- Data Quality Log
CREATE TABLE LOG.Data_Quality_Log (
    QualityLogID BIGINT IDENTITY(1,1) PRIMARY KEY,
    TableName NVARCHAR(255),
    QualityRule NVARCHAR(255),
    QualityScore DECIMAL(5,2),
    RecordsChecked BIGINT,
    RecordsPassed BIGINT,
    RecordsFailed BIGINT,
    ExecutionDate DATETIME2 DEFAULT GETDATE(),
    BatchID NVARCHAR(100)
);

-- Forecast Accuracy Log
CREATE TABLE LOG.Forecast_Accuracy_Log (
    AccuracyLogID BIGINT IDENTITY(1,1) PRIMARY KEY,
    ForecastType NVARCHAR(100),
    ForecastHorizon NVARCHAR(50),
    MAPE DECIMAL(8,4),
    RMSE DECIMAL(15,6),
    MAE DECIMAL(15,6),
    AccuracyDate DATE,
    CreatedDate DATETIME2 DEFAULT GETDATE()
);

-- =====================================================
-- Views for Analytics
-- =====================================================

-- Energy Consumption Summary
CREATE VIEW ENERGY.vw_Energy_Consumption_Summary AS
SELECT 
    c.CustomerID,
    c.CustomerNumber,
    c.CustomerName,
    c.CustomerType,
    c.ServiceClass,
    COUNT(smr.ReadingID) as TotalReadings,
    SUM(smr.EnergyConsumption) as TotalConsumption,
    AVG(smr.EnergyConsumption) as AvgConsumption,
    MAX(smr.EnergyConsumption) as PeakConsumption,
    SUM(smr.TotalCost) as TotalCost,
    MAX(smr.ReadingTimestamp) as LastReadingDate
FROM CUSTOMER.Energy_Customers c
LEFT JOIN ENERGY.Smart_Meter_Readings smr ON c.CustomerID = smr.CustomerID
WHERE c.IsActive = 1
  AND smr.ReadingTimestamp >= DATEADD(MONTH, -12, GETDATE())
GROUP BY c.CustomerID, c.CustomerNumber, c.CustomerName, c.CustomerType, c.ServiceClass;
GO

-- Grid Performance Summary
CREATE VIEW GRID.vw_Grid_Performance_Summary AS
SELECT 
    i.InfrastructureID,
    i.AssetID,
    i.AssetName,
    i.AssetType,
    i.Location,
    AVG(pm.Load) as AvgLoad,
    MAX(pm.Load) as PeakLoad,
    AVG(pm.Efficiency) as AvgEfficiency,
    AVG(pm.Reliability) as AvgReliability,
    AVG(pm.AvailabilityPercentage) as AvgAvailability,
    SUM(pm.OutageMinutes) as TotalOutageMinutes,
    COUNT(CASE WHEN pm.AlertFlag = 1 THEN 1 END) as AlertCount
FROM GRID.Infrastructure i
LEFT JOIN GRID.Performance_Metrics pm ON i.InfrastructureID = pm.InfrastructureID
WHERE i.IsActive = 1
  AND pm.MetricTimestamp >= DATEADD(MONTH, -3, GETDATE())
GROUP BY i.InfrastructureID, i.AssetID, i.AssetName, i.AssetType, i.Location;
GO

-- Renewable Energy Summary
CREATE VIEW SUSTAIN.vw_Renewable_Energy_Summary AS
SELECT 
    gs.SourceID,
    gs.SourceCode,
    gs.SourceName,
    gs.SourceType,
    gs.FuelType,
    gs.Capacity,
    SUM(gd.EnergyGenerated) as TotalGeneration,
    AVG(gd.CapacityFactor) as AvgCapacityFactor,
    SUM(gd.CarbonEmissions) as TotalEmissions,
    AVG(gd.OperatingCost) as AvgOperatingCost,
    COUNT(rec.RECID) as RECsIssued
FROM ENERGY.Generation_Sources gs
LEFT JOIN ENERGY.Generation_Data gd ON gs.SourceID = gd.SourceID
LEFT JOIN SUSTAIN.Renewable_Energy_Credits rec ON gs.SourceID = rec.SourceID
WHERE gs.IsActive = 1
  AND gs.IsRenewable = 1
  AND gd.GenerationTimestamp >= DATEADD(MONTH, -12, GETDATE())
GROUP BY gs.SourceID, gs.SourceCode, gs.SourceName, gs.SourceType, gs.FuelType, gs.Capacity;
GO

PRINT 'Energy & Utilities Analytics Database created successfully!';

-- Enhanced Energy Utilities Analytics Database Schema
-- Additional tables for comprehensive energy analytics

-- =============================================
-- Fact Tables for Energy Analytics
-- =============================================

-- Smart Meter Readings Fact Table
CREATE TABLE [fact].[SmartMeterReadings] (
    [ReadingID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [MeterID] NVARCHAR(50) NOT NULL,
    [CustomerID] NVARCHAR(50) NOT NULL,
    [ReadingDateTime] DATETIME2(3) NOT NULL,
    [KWH_Usage] DECIMAL(18,6) NOT NULL,
    [KW_Demand] DECIMAL(18,6) NULL,
    [Voltage] DECIMAL(8,3) NULL,
    [PowerFactor] DECIMAL(5,3) NULL,
    [Temperature] DECIMAL(5,2) NULL,
    [TariffRate] DECIMAL(8,4) NULL,
    [BillingAmount] DECIMAL(10,2) NULL,
    [QualityCode] NVARCHAR(10) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE(),
    INDEX IX_SmartMeterReadings_DateTime NONCLUSTERED ([ReadingDateTime]),
    INDEX IX_SmartMeterReadings_Customer NONCLUSTERED ([CustomerID]),
    INDEX IX_SmartMeterReadings_Meter NONCLUSTERED ([MeterID])
);

-- Grid Operations Fact Table
CREATE TABLE [fact].[GridOperations] (
    [OperationID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [SubstationID] NVARCHAR(50) NOT NULL,
    [DeviceID] NVARCHAR(50) NOT NULL,
    [DeviceType] NVARCHAR(50) NOT NULL,
    [Timestamp] DATETIME2(3) NOT NULL,
    [Voltage] DECIMAL(8,3) NOT NULL,
    [Current] DECIMAL(8,3) NOT NULL,
    [Power] DECIMAL(12,3) NOT NULL,
    [Frequency] DECIMAL(6,3) NOT NULL,
    [Temperature] DECIMAL(5,2) NULL,
    [Status] NVARCHAR(20) NOT NULL,
    [AlarmLevel] NVARCHAR(20) NULL,
    [LoadFactor] DECIMAL(5,3) NULL,
    [PowerFactor] DECIMAL(5,3) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE(),
    INDEX IX_GridOperations_Timestamp NONCLUSTERED ([Timestamp]),
    INDEX IX_GridOperations_Substation NONCLUSTERED ([SubstationID]),
    INDEX IX_GridOperations_Device NONCLUSTERED ([DeviceID])
);

-- Weather Data Fact Table
CREATE TABLE [fact].[WeatherData] (
    [WeatherID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [StationID] NVARCHAR(50) NOT NULL,
    [ObservationTime] DATETIME2(3) NOT NULL,
    [Temperature] DECIMAL(5,2) NOT NULL,
    [Humidity] DECIMAL(5,2) NULL,
    [WindSpeed] DECIMAL(5,2) NULL,
    [WindDirection] DECIMAL(5,1) NULL,
    [SolarIrradiance] DECIMAL(8,3) NULL,
    [Pressure] DECIMAL(8,2) NULL,
    [CloudCover] DECIMAL(5,2) NULL,
    [Visibility] DECIMAL(5,2) NULL,
    [UVIndex] DECIMAL(3,1) NULL,
    [CoolingDegreeDays] DECIMAL(5,2) NULL,
    [HeatingDegreeDays] DECIMAL(5,2) NULL,
    [SolarPotential] DECIMAL(8,3) NULL,
    [WindPotential] DECIMAL(8,3) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE(),
    INDEX IX_WeatherData_Time NONCLUSTERED ([ObservationTime]),
    INDEX IX_WeatherData_Station NONCLUSTERED ([StationID])
);

-- Market Data Fact Table
CREATE TABLE [fact].[MarketData] (
    [MarketID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [MarketRegion] NVARCHAR(50) NOT NULL,
    [PricingNode] NVARCHAR(50) NOT NULL,
    [Timestamp] DATETIME2(3) NOT NULL,
    [LMP_Price] DECIMAL(10,4) NOT NULL,
    [Energy_Price] DECIMAL(10,4) NOT NULL,
    [Congestion_Price] DECIMAL(10,4) NULL,
    [Loss_Price] DECIMAL(10,4) NULL,
    [Demand_MW] DECIMAL(12,3) NOT NULL,
    [Supply_MW] DECIMAL(12,3) NOT NULL,
    [Reserve_MW] DECIMAL(12,3) NULL,
    [Regulation_Price] DECIMAL(10,4) NULL,
    [Spinning_Reserve_Price] DECIMAL(10,4) NULL,
    [Non_Spinning_Reserve_Price] DECIMAL(10,4) NULL,
    [PriceVolatility] DECIMAL(8,4) NULL,
    [SupplyDemandRatio] DECIMAL(8,4) NULL,
    [MarketStress] NVARCHAR(20) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE(),
    INDEX IX_MarketData_Timestamp NONCLUSTERED ([Timestamp]),
    INDEX IX_MarketData_Region NONCLUSTERED ([MarketRegion])
);

-- Demand Forecast Fact Table
CREATE TABLE [fact].[DemandForecast] (
    [ForecastID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [ForecastTimestamp] DATETIME2(3) NOT NULL,
    [PredictedDemand_MW] DECIMAL(12,3) NOT NULL,
    [ConfidenceLower] DECIMAL(12,3) NULL,
    [ConfidenceUpper] DECIMAL(12,3) NULL,
    [ModelVersion] NVARCHAR(50) NOT NULL,
    [ForecastHorizon] INT NOT NULL,
    [ActualDemand_MW] DECIMAL(12,3) NULL,
    [ForecastError] DECIMAL(8,4) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE(),
    INDEX IX_DemandForecast_Timestamp NONCLUSTERED ([ForecastTimestamp]),
    INDEX IX_DemandForecast_Model NONCLUSTERED ([ModelVersion])
);

-- Solar Generation Fact Table
CREATE TABLE [fact].[SolarGeneration] (
    [SolarID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [SolarFarmID] NVARCHAR(50) NOT NULL,
    [Timestamp] DATETIME2(3) NOT NULL,
    [ActualGeneration_MW] DECIMAL(12,3) NOT NULL,
    [ForecastGeneration_MW] DECIMAL(12,3) NULL,
    [SolarIrradiance] DECIMAL(8,3) NOT NULL,
    [PanelTemperature] DECIMAL(5,2) NULL,
    [Efficiency] DECIMAL(5,3) NOT NULL,
    [Availability] DECIMAL(5,3) NOT NULL,
    [CapacityFactor] DECIMAL(5,3) NULL,
    [PerformanceRatio] DECIMAL(5,3) NULL,
    [WeatherImpact] DECIMAL(5,3) NULL,
    [QualityScore] DECIMAL(5,3) NULL,
    [Status] NVARCHAR(50) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE(),
    INDEX IX_SolarGeneration_Timestamp NONCLUSTERED ([Timestamp]),
    INDEX IX_SolarGeneration_Farm NONCLUSTERED ([SolarFarmID])
);

-- Wind Generation Fact Table
CREATE TABLE [fact].[WindGeneration] (
    [WindID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [WindFarmID] NVARCHAR(50) NOT NULL,
    [Timestamp] DATETIME2(3) NOT NULL,
    [ActualGeneration_MW] DECIMAL(12,3) NOT NULL,
    [ForecastGeneration_MW] DECIMAL(12,3) NULL,
    [WindSpeed] DECIMAL(5,2) NOT NULL,
    [WindDirection] DECIMAL(5,1) NULL,
    [AirDensity] DECIMAL(6,4) NULL,
    [Availability] DECIMAL(5,3) NOT NULL,
    [TurbinesOnline] INT NOT NULL,
    [CapacityFactor] DECIMAL(5,3) NULL,
    [WindEfficiency] DECIMAL(5,3) NULL,
    [TurbineUtilization] DECIMAL(5,3) NULL,
    [GenerationVariability] DECIMAL(5,3) NULL,
    [Status] NVARCHAR(50) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE(),
    INDEX IX_WindGeneration_Timestamp NONCLUSTERED ([Timestamp]),
    INDEX IX_WindGeneration_Farm NONCLUSTERED ([WindFarmID])
);

-- Battery Storage Fact Table
CREATE TABLE [fact].[BatteryStorage] (
    [BatteryID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [BatterySystemID] NVARCHAR(50) NOT NULL,
    [Timestamp] DATETIME2(3) NOT NULL,
    [StateOfCharge] DECIMAL(5,3) NOT NULL,
    [ChargingPower_MW] DECIMAL(12,3) NULL,
    [DischargingPower_MW] DECIMAL(12,3) NULL,
    [Efficiency] DECIMAL(5,3) NOT NULL,
    [Temperature] DECIMAL(5,2) NULL,
    [CycleCount] INT NULL,
    [HealthStatus] DECIMAL(5,3) NULL,
    [AvailableCapacity_MWh] DECIMAL(12,3) NULL,
    [AvailableDischarge_MWh] DECIMAL(12,3) NULL,
    [RoundTripEfficiency] DECIMAL(5,3) NULL,
    [DegradationRate] DECIMAL(8,6) NULL,
    [ChargeLevel] NVARCHAR(20) NULL,
    [OperationMode] NVARCHAR(20) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE(),
    INDEX IX_BatteryStorage_Timestamp NONCLUSTERED ([Timestamp]),
    INDEX IX_BatteryStorage_System NONCLUSTERED ([BatterySystemID])
);

-- Customer Analytics Fact Table
CREATE TABLE [fact].[CustomerAnalytics] (
    [AnalyticsID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [CustomerID] NVARCHAR(50) NOT NULL,
    [AnalysisDate] DATE NOT NULL,
    [KWH_Usage] DECIMAL(18,6) NOT NULL,
    [KW_Demand] DECIMAL(18,6) NULL,
    [BillingAmount] DECIMAL(10,2) NULL,
    [UsageCategory] NVARCHAR(50) NULL,
    [UsageTrend] DECIMAL(8,4) NULL,
    [SeasonalVariance] DECIMAL(8,4) NULL,
    [PaymentScore] INT NULL,
    [EfficiencyRating] NVARCHAR(20) NULL,
    [ConservationEligible] NVARCHAR(10) NULL,
    [PreviousUsage] DECIMAL(18,6) NULL,
    [MovingAvg12Month] DECIMAL(18,6) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE(),
    INDEX IX_CustomerAnalytics_Customer NONCLUSTERED ([CustomerID]),
    INDEX IX_CustomerAnalytics_Date NONCLUSTERED ([AnalysisDate])
);

-- Sustainability Metrics Fact Table
CREATE TABLE [fact].[SustainabilityMetrics] (
    [MetricID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [ReportYear] INT NOT NULL,
    [ReportMonth] INT NOT NULL,
    [EnergySource] NVARCHAR(50) NOT NULL,
    [TotalGeneration_MW] DECIMAL(18,6) NOT NULL,
    [EmissionFactor_CO2_per_MWh] DECIMAL(8,4) NOT NULL,
    [CO2_Emissions_Tons] DECIMAL(18,6) NOT NULL,
    [GenerationMixPercent] DECIMAL(5,3) NOT NULL,
    [RenewablePercent] DECIMAL(5,3) NULL,
    [CarbonIntensity] DECIMAL(8,4) NULL,
    [EnvironmentalScore] INT NULL,
    [SustainabilityRating] NVARCHAR(20) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE(),
    INDEX IX_SustainabilityMetrics_Period NONCLUSTERED ([ReportYear], [ReportMonth]),
    INDEX IX_SustainabilityMetrics_Source NONCLUSTERED ([EnergySource])
);

-- =============================================
-- Dimension Tables
-- =============================================

-- Customer Dimension
CREATE TABLE [dim].[Customer] (
    [CustomerKey] INT IDENTITY(1,1) PRIMARY KEY,
    [CustomerID] NVARCHAR(50) NOT NULL UNIQUE,
    [AccountNumber] NVARCHAR(50) NOT NULL,
    [CustomerType] NVARCHAR(50) NOT NULL,
    [RateClass] NVARCHAR(50) NULL,
    [ServiceAddress] NVARCHAR(255) NULL,
    [City] NVARCHAR(100) NULL,
    [State] NVARCHAR(50) NULL,
    [ZipCode] NVARCHAR(20) NULL,
    [ServiceStartDate] DATE NULL,
    [IsActive] BIT DEFAULT 1,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE(),
    [ModifiedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- Meter Dimension
CREATE TABLE [dim].[Meter] (
    [MeterKey] INT IDENTITY(1,1) PRIMARY KEY,
    [MeterID] NVARCHAR(50) NOT NULL UNIQUE,
    [CustomerID] NVARCHAR(50) NOT NULL,
    [MeterType] NVARCHAR(50) NOT NULL,
    [Manufacturer] NVARCHAR(100) NULL,
    [Model] NVARCHAR(100) NULL,
    [InstallationDate] DATE NULL,
    [LastMaintenanceDate] DATE NULL,
    [IsActive] BIT DEFAULT 1,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE(),
    [ModifiedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- =============================================
-- Staging Tables
-- =============================================

-- Staging table for smart meter data
CREATE TABLE [staging].[SmartMeterReadings] (
    [MeterID] NVARCHAR(50) NOT NULL,
    [CustomerID] NVARCHAR(50) NOT NULL,
    [ReadingDateTime] DATETIME2(3) NOT NULL,
    [KWH_Usage] DECIMAL(18,6) NOT NULL,
    [KW_Demand] DECIMAL(18,6) NULL,
    [Voltage] DECIMAL(8,3) NULL,
    [PowerFactor] DECIMAL(5,3) NULL,
    [Temperature] DECIMAL(5,2) NULL,
    [TariffRate] DECIMAL(8,4) NULL,
    [BillingAmount] DECIMAL(10,2) NULL,
    [QualityCode] NVARCHAR(10) NULL,
    [ProcessedFlag] BIT DEFAULT 0,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- Staging table for grid operations
CREATE TABLE [staging].[GridOperations] (
    [SubstationID] NVARCHAR(50) NOT NULL,
    [DeviceID] NVARCHAR(50) NOT NULL,
    [DeviceType] NVARCHAR(50) NOT NULL,
    [Timestamp] DATETIME2(3) NOT NULL,
    [Voltage] DECIMAL(8,3) NOT NULL,
    [Current] DECIMAL(8,3) NOT NULL,
    [Power] DECIMAL(12,3) NOT NULL,
    [Frequency] DECIMAL(6,3) NOT NULL,
    [Temperature] DECIMAL(5,2) NULL,
    [Status] NVARCHAR(20) NOT NULL,
    [AlarmLevel] NVARCHAR(20) NULL,
    [LoadFactor] DECIMAL(5,3) NULL,
    [PowerFactor] DECIMAL(5,3) NULL,
    [ProcessedFlag] BIT DEFAULT 0,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- Staging table for weather data
CREATE TABLE [staging].[WeatherData] (
    [StationID] NVARCHAR(50) NOT NULL,
    [ObservationTime] DATETIME2(3) NOT NULL,
    [Temperature] DECIMAL(5,2) NOT NULL,
    [Humidity] DECIMAL(5,2) NULL,
    [WindSpeed] DECIMAL(5,2) NULL,
    [WindDirection] DECIMAL(5,1) NULL,
    [SolarIrradiance] DECIMAL(8,3) NULL,
    [Pressure] DECIMAL(8,2) NULL,
    [CloudCover] DECIMAL(5,2) NULL,
    [Visibility] DECIMAL(5,2) NULL,
    [UVIndex] DECIMAL(3,1) NULL,
    [ProcessedFlag] BIT DEFAULT 0,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- Staging table for market data
CREATE TABLE [staging].[MarketData] (
    [MarketRegion] NVARCHAR(50) NOT NULL,
    [PricingNode] NVARCHAR(50) NOT NULL,
    [Timestamp] DATETIME2(3) NOT NULL,
    [LMP_Price] DECIMAL(10,4) NOT NULL,
    [Energy_Price] DECIMAL(10,4) NOT NULL,
    [Congestion_Price] DECIMAL(10,4) NULL,
    [Loss_Price] DECIMAL(10,4) NULL,
    [Demand_MW] DECIMAL(12,3) NOT NULL,
    [Supply_MW] DECIMAL(12,3) NOT NULL,
    [Reserve_MW] DECIMAL(12,3) NULL,
    [Regulation_Price] DECIMAL(10,4) NULL,
    [Spinning_Reserve_Price] DECIMAL(10,4) NULL,
    [Non_Spinning_Reserve_Price] DECIMAL(10,4) NULL,
    [ProcessedFlag] BIT DEFAULT 0,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- =============================================
-- Alert and Control Tables
-- =============================================

-- Price Alerts
CREATE TABLE [alerts].[PriceAlerts] (
    [AlertID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [MarketRegion] NVARCHAR(50) NOT NULL,
    [PricingNode] NVARCHAR(50) NOT NULL,
    [Timestamp] DATETIME2(3) NOT NULL,
    [LMP_Price] DECIMAL(10,4) NOT NULL,
    [AlertType] NVARCHAR(50) NOT NULL,
    [AlertLevel] NVARCHAR(20) NOT NULL,
    [IsProcessed] BIT DEFAULT 0,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- High Usage Customer Alerts
CREATE TABLE [alerts].[HighUsageCustomers] (
    [AlertID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [CustomerID] NVARCHAR(50) NOT NULL,
    [UsageAmount] DECIMAL(18,6) NOT NULL,
    [UsageCategory] NVARCHAR(50) NOT NULL,
    [AlertDate] DATE NOT NULL,
    [IsProcessed] BIT DEFAULT 0,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- Grid Control Commands
CREATE TABLE [control].[GridCommands] (
    [CommandID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [OptimizationID] NVARCHAR(50) NOT NULL,
    [DeviceID] NVARCHAR(50) NOT NULL,
    [CommandType] NVARCHAR(50) NOT NULL,
    [CommandValue] DECIMAL(12,3) NOT NULL,
    [Priority] INT NOT NULL,
    [ScheduledTime] DATETIME2(3) NOT NULL,
    [ExecutedTime] DATETIME2(3) NULL,
    [Status] NVARCHAR(20) DEFAULT 'PENDING',
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- =============================================
-- Machine Learning and Analytics Tables
-- =============================================

-- ML Training Data
CREATE TABLE [ml].[TrainingData] (
    [TrainingID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [Timestamp] DATETIME2(3) NOT NULL,
    [TotalDemand_MW] DECIMAL(12,3) NOT NULL,
    [Temperature] DECIMAL(5,2) NULL,
    [Humidity] DECIMAL(5,2) NULL,
    [CoolingDegreeDays] DECIMAL(5,2) NULL,
    [HeatingDegreeDays] DECIMAL(5,2) NULL,
    [LMP_Price] DECIMAL(10,4) NULL,
    [HourOfDay] INT NOT NULL,
    [DayOfWeek] INT NOT NULL,
    [MonthOfYear] INT NOT NULL,
    [IsWeekend] BIT NOT NULL,
    [PrevHourDemand] DECIMAL(12,3) NULL,
    [SameDayLastWeek] DECIMAL(12,3) NULL,
    [MovingAvg24h] DECIMAL(12,3) NULL,
    [TempDemandInteraction] DECIMAL(12,3) NULL,
    [PriceElasticity] DECIMAL(8,4) NULL,
    [SeasonalFactor] DECIMAL(5,3) NULL,
    [DemandVolatility] DECIMAL(8,4) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- Grid Analysis Results
CREATE TABLE [staging].[GridAnalysis] (
    [AnalysisID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [SubstationID] NVARCHAR(50) NOT NULL,
    [DeviceID] NVARCHAR(50) NOT NULL,
    [Timestamp] DATETIME2(3) NOT NULL,
    [LoadStatus] NVARCHAR(50) NOT NULL,
    [GridIssue] NVARCHAR(50) NOT NULL,
    [OptimizationPriority] INT NOT NULL,
    [RenewableUtilization] DECIMAL(8,4) NULL,
    [LoadBalanceOpportunity] NVARCHAR(20) NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- Optimization Results
CREATE TABLE [fact].[OptimizationResults] (
    [ResultID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [OptimizationID] NVARCHAR(50) NOT NULL,
    [ExecutionTime] DECIMAL(8,3) NOT NULL,
    [ObjectiveValue] DECIMAL(18,6) NOT NULL,
    [ConvergenceStatus] NVARCHAR(50) NOT NULL,
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- Conservation Program Candidates
CREATE TABLE [programs].[ConservationCandidates] (
    [CandidateID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [CustomerID] NVARCHAR(50) NOT NULL,
    [ProgramType] NVARCHAR(100) NOT NULL,
    [EligibilityScore] DECIMAL(5,2) NOT NULL,
    [PotentialSavings] DECIMAL(10,2) NULL,
    [RecommendationDate] DATE NOT NULL,
    [Status] NVARCHAR(20) DEFAULT 'PENDING',
    [CreatedDate] DATETIME2(3) DEFAULT GETDATE()
);

-- =============================================
-- Indexes for Performance Optimization
-- =============================================

-- Additional indexes for fact tables
CREATE INDEX IX_SmartMeterReadings_CustomerDateTime ON [fact].[SmartMeterReadings] ([CustomerID], [ReadingDateTime]);
CREATE INDEX IX_GridOperations_SubstationTimestamp ON [fact].[GridOperations] ([SubstationID], [Timestamp]);
CREATE INDEX IX_WeatherData_StationTime ON [fact].[WeatherData] ([StationID], [ObservationTime]);
CREATE INDEX IX_MarketData_RegionTimestamp ON [fact].[MarketData] ([MarketRegion], [Timestamp]);

-- Columnstore indexes for analytics workloads
CREATE NONCLUSTERED COLUMNSTORE INDEX NCCI_SmartMeterReadings_Analytics 
ON [fact].[SmartMeterReadings] ([ReadingDateTime], [CustomerID], [KWH_Usage], [KW_Demand], [BillingAmount]);

CREATE NONCLUSTERED COLUMNSTORE INDEX NCCI_GridOperations_Analytics 
ON [fact].[GridOperations] ([Timestamp], [SubstationID], [Power], [LoadFactor], [Status]);

CREATE NONCLUSTERED COLUMNSTORE INDEX NCCI_WeatherData_Analytics 
ON [fact].[WeatherData] ([ObservationTime], [Temperature], [SolarIrradiance], [WindSpeed]);

CREATE NONCLUSTERED COLUMNSTORE INDEX NCCI_MarketData_Analytics 
ON [fact].[MarketData] ([Timestamp], [MarketRegion], [LMP_Price], [Demand_MW], [Supply_MW]);

PRINT 'Enhanced Energy Utilities Analytics database schema created successfully.';