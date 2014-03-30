-- =============================================
-- Energy Utilities Analytics - Sample Data Generation
-- =============================================

USE EnergyUtilitiesDW;
GO

-- =============================================
-- Generate Sample Dimension Data
-- =============================================

-- Sample Customers
INSERT INTO [dim].[Customer] (CustomerID, AccountNumber, CustomerType, RateClass, ServiceAddress, City, State, ZipCode, ServiceStartDate)
VALUES 
    ('CUST001', 'ACC001001', 'RESIDENTIAL', 'R1', '123 Main St', 'Austin', 'TX', '78701', '2020-01-15'),
    ('CUST002', 'ACC001002', 'RESIDENTIAL', 'R1', '456 Oak Ave', 'Austin', 'TX', '78702', '2019-03-22'),
    ('CUST003', 'ACC001003', 'RESIDENTIAL', 'R2', '789 Pine Rd', 'Austin', 'TX', '78703', '2021-06-10'),
    ('CUST004', 'ACC002001', 'COMMERCIAL', 'C1', '100 Business Blvd', 'Austin', 'TX', '78704', '2018-09-05'),
    ('CUST005', 'ACC002002', 'COMMERCIAL', 'C2', '200 Commerce St', 'Austin', 'TX', '78705', '2020-11-18'),
    ('CUST006', 'ACC003001', 'INDUSTRIAL', 'I1', '500 Industrial Way', 'Austin', 'TX', '78706', '2017-04-12'),
    ('CUST007', 'ACC001004', 'RESIDENTIAL', 'R1', '321 Elm St', 'Dallas', 'TX', '75201', '2019-08-30'),
    ('CUST008', 'ACC001005', 'RESIDENTIAL', 'R2', '654 Cedar Ave', 'Dallas', 'TX', '75202', '2020-12-03'),
    ('CUST009', 'ACC002003', 'COMMERCIAL', 'C1', '150 Corporate Dr', 'Dallas', 'TX', '75203', '2018-02-14'),
    ('CUST010', 'ACC003002', 'INDUSTRIAL', 'I2', '800 Manufacturing Ln', 'Dallas', 'TX', '75204', '2016-07-25');

-- Sample Meters
INSERT INTO [dim].[Meter] (MeterID, CustomerID, MeterType, Manufacturer, Model, InstallationDate)
VALUES 
    ('MTR001', 'CUST001', 'SMART_ELECTRIC', 'Itron', 'OpenWay CENTRON', '2020-01-20'),
    ('MTR002', 'CUST002', 'SMART_ELECTRIC', 'Landis+Gyr', 'E350', '2019-03-25'),
    ('MTR003', 'CUST003', 'SMART_ELECTRIC', 'Itron', 'OpenWay CENTRON', '2021-06-15'),
    ('MTR004', 'CUST004', 'SMART_ELECTRIC', 'Schneider', 'ION7650', '2018-09-10'),
    ('MTR005', 'CUST005', 'SMART_ELECTRIC', 'Landis+Gyr', 'E470', '2020-11-22'),
    ('MTR006', 'CUST006', 'SMART_ELECTRIC', 'Schneider', 'ION8650', '2017-04-18'),
    ('MTR007', 'CUST007', 'SMART_ELECTRIC', 'Itron', 'OpenWay CENTRON', '2019-09-05'),
    ('MTR008', 'CUST008', 'SMART_ELECTRIC', 'Landis+Gyr', 'E350', '2020-12-08'),
    ('MTR009', 'CUST009', 'SMART_ELECTRIC', 'Schneider', 'ION7650', '2018-02-20'),
    ('MTR010', 'CUST010', 'SMART_ELECTRIC', 'Schneider', 'ION8650', '2016-08-01');

-- =============================================
-- Generate Sample Smart Meter Readings
-- =============================================

DECLARE @StartDate DATETIME2(3) = DATEADD(DAY, -30, GETDATE());
DECLARE @EndDate DATETIME2(3) = GETDATE();
DECLARE @CurrentDate DATETIME2(3) = @StartDate;

WHILE @CurrentDate <= @EndDate
BEGIN
    -- Generate hourly readings for each meter
    DECLARE @Hour INT = 0;
    WHILE @Hour < 24
    BEGIN
        INSERT INTO [fact].[SmartMeterReadings] (
            MeterID, CustomerID, ReadingDateTime, KWH_Usage, KW_Demand, 
            Voltage, PowerFactor, Temperature, TariffRate, BillingAmount, QualityCode
        )
        SELECT 
            m.MeterID,
            m.CustomerID,
            DATEADD(HOUR, @Hour, @CurrentDate),
            CASE 
                WHEN c.CustomerType = 'RESIDENTIAL' THEN 
                    ROUND(RAND(CHECKSUM(NEWID())) * 3 + 0.5 + 
                          CASE WHEN @Hour BETWEEN 18 AND 22 THEN 2 ELSE 0 END, 3)
                WHEN c.CustomerType = 'COMMERCIAL' THEN 
                    ROUND(RAND(CHECKSUM(NEWID())) * 15 + 5 + 
                          CASE WHEN @Hour BETWEEN 8 AND 18 THEN 10 ELSE 0 END, 3)
                ELSE 
                    ROUND(RAND(CHECKSUM(NEWID())) * 50 + 20, 3)
            END,
            CASE 
                WHEN c.CustomerType = 'RESIDENTIAL' THEN 
                    ROUND(RAND(CHECKSUM(NEWID())) * 8 + 2, 3)
                WHEN c.CustomerType = 'COMMERCIAL' THEN 
                    ROUND(RAND(CHECKSUM(NEWID())) * 40 + 10, 3)
                ELSE 
                    ROUND(RAND(CHECKSUM(NEWID())) * 150 + 50, 3)
            END,
            ROUND(RAND(CHECKSUM(NEWID())) * 10 + 115, 2), -- Voltage
            ROUND(RAND(CHECKSUM(NEWID())) * 0.2 + 0.85, 3), -- Power Factor
            ROUND(RAND(CHECKSUM(NEWID())) * 20 + 70, 1), -- Temperature
            CASE 
                WHEN @Hour BETWEEN 14 AND 19 THEN 0.15 -- Peak rate
                WHEN @Hour BETWEEN 6 AND 14 OR @Hour BETWEEN 19 AND 22 THEN 0.10 -- Mid-peak
                ELSE 0.06 -- Off-peak
            END,
            NULL, -- Will be calculated
            'GOOD'
        FROM [dim].[Meter] m
        INNER JOIN [dim].[Customer] c ON m.CustomerID = c.CustomerID;
        
        SET @Hour = @Hour + 1;
    END
    
    SET @CurrentDate = DATEADD(DAY, 1, @CurrentDate);
END

-- Update billing amounts
UPDATE [fact].[SmartMeterReadings] 
SET BillingAmount = ROUND(KWH_Usage * TariffRate, 2);

-- =============================================
-- Generate Sample Grid Operations Data
-- =============================================

SET @CurrentDate = @StartDate;

WHILE @CurrentDate <= @EndDate
BEGIN
    DECLARE @Hour2 INT = 0;
    WHILE @Hour2 < 24
    BEGIN
        -- Generate 15-minute interval readings for grid devices
        DECLARE @Interval INT = 0;
        WHILE @Interval < 4
        BEGIN
            INSERT INTO [fact].[GridOperations] (
                SubstationID, DeviceID, DeviceType, Timestamp, Voltage, Current, Power,
                Frequency, Temperature, Status, AlarmLevel, LoadFactor, PowerFactor
            )
            VALUES 
                ('SUB001', 'TXF001', 'TRANSFORMER', DATEADD(MINUTE, @Interval * 15, DATEADD(HOUR, @Hour2, @CurrentDate)),
                 ROUND(RAND(CHECKSUM(NEWID())) * 10 + 115, 2), ROUND(RAND(CHECKSUM(NEWID())) * 200 + 100, 2),
                 ROUND(RAND(CHECKSUM(NEWID())) * 5000 + 2000, 2), ROUND(RAND(CHECKSUM(NEWID())) * 0.5 + 59.8, 2),
                 ROUND(RAND(CHECKSUM(NEWID())) * 30 + 60, 1), 'NORMAL', NULL,
                 ROUND(RAND(CHECKSUM(NEWID())) * 0.4 + 0.5, 3), ROUND(RAND(CHECKSUM(NEWID())) * 0.1 + 0.9, 3)),
                
                ('SUB001', 'BRK001', 'BREAKER', DATEADD(MINUTE, @Interval * 15, DATEADD(HOUR, @Hour2, @CurrentDate)),
                 ROUND(RAND(CHECKSUM(NEWID())) * 10 + 115, 2), ROUND(RAND(CHECKSUM(NEWID())) * 150 + 75, 2),
                 ROUND(RAND(CHECKSUM(NEWID())) * 3000 + 1500, 2), ROUND(RAND(CHECKSUM(NEWID())) * 0.5 + 59.8, 2),
                 ROUND(RAND(CHECKSUM(NEWID())) * 25 + 55, 1), 'NORMAL', NULL,
                 ROUND(RAND(CHECKSUM(NEWID())) * 0.3 + 0.6, 3), ROUND(RAND(CHECKSUM(NEWID())) * 0.1 + 0.9, 3)),
                
                ('SUB002', 'TXF002', 'TRANSFORMER', DATEADD(MINUTE, @Interval * 15, DATEADD(HOUR, @Hour2, @CurrentDate)),
                 ROUND(RAND(CHECKSUM(NEWID())) * 10 + 115, 2), ROUND(RAND(CHECKSUM(NEWID())) * 180 + 90, 2),
                 ROUND(RAND(CHECKSUM(NEWID())) * 4500 + 2250, 2), ROUND(RAND(CHECKSUM(NEWID())) * 0.5 + 59.8, 2),
                 ROUND(RAND(CHECKSUM(NEWID())) * 28 + 58, 1), 'NORMAL', NULL,
                 ROUND(RAND(CHECKSUM(NEWID())) * 0.35 + 0.55, 3), ROUND(RAND(CHECKSUM(NEWID())) * 0.1 + 0.9, 3));
            
            SET @Interval = @Interval + 1;
        END
        SET @Hour2 = @Hour2 + 1;
    END
    SET @CurrentDate = DATEADD(DAY, 1, @CurrentDate);
END

-- =============================================
-- Generate Sample Weather Data
-- =============================================

SET @CurrentDate = @StartDate;

WHILE @CurrentDate <= @EndDate
BEGIN
    DECLARE @Hour3 INT = 0;
    WHILE @Hour3 < 24
    BEGIN
        INSERT INTO [fact].[WeatherData] (
            StationID, ObservationTime, Temperature, Humidity, WindSpeed, WindDirection,
            SolarIrradiance, Pressure, CloudCover, Visibility, UVIndex,
            CoolingDegreeDays, HeatingDegreeDays, SolarPotential, WindPotential
        )
        VALUES 
            ('WS001', DATEADD(HOUR, @Hour3, @CurrentDate),
             ROUND(RAND(CHECKSUM(NEWID())) * 30 + 60, 1), -- Temperature 60-90F
             ROUND(RAND(CHECKSUM(NEWID())) * 40 + 40, 1), -- Humidity 40-80%
             ROUND(RAND(CHECKSUM(NEWID())) * 15 + 5, 1), -- Wind Speed 5-20 mph
             ROUND(RAND(CHECKSUM(NEWID())) * 360, 0), -- Wind Direction 0-360 degrees
             CASE WHEN @Hour3 BETWEEN 6 AND 18 THEN ROUND(RAND(CHECKSUM(NEWID())) * 800 + 200, 0) ELSE 0 END, -- Solar Irradiance
             ROUND(RAND(CHECKSUM(NEWID())) * 2 + 29.8, 2), -- Pressure
             ROUND(RAND(CHECKSUM(NEWID())) * 100, 0), -- Cloud Cover
             ROUND(RAND(CHECKSUM(NEWID())) * 5 + 5, 1), -- Visibility
             CASE WHEN @Hour3 BETWEEN 10 AND 16 THEN ROUND(RAND(CHECKSUM(NEWID())) * 8 + 2, 0) ELSE 0 END, -- UV Index
             NULL, NULL, NULL, NULL), -- Will be calculated
            
            ('WS002', DATEADD(HOUR, @Hour3, @CurrentDate),
             ROUND(RAND(CHECKSUM(NEWID())) * 25 + 65, 1), -- Temperature 65-90F
             ROUND(RAND(CHECKSUM(NEWID())) * 35 + 45, 1), -- Humidity 45-80%
             ROUND(RAND(CHECKSUM(NEWID())) * 12 + 8, 1), -- Wind Speed 8-20 mph
             ROUND(RAND(CHECKSUM(NEWID())) * 360, 0), -- Wind Direction
             CASE WHEN @Hour3 BETWEEN 6 AND 18 THEN ROUND(RAND(CHECKSUM(NEWID())) * 750 + 250, 0) ELSE 0 END,
             ROUND(RAND(CHECKSUM(NEWID())) * 2 + 29.9, 2),
             ROUND(RAND(CHECKSUM(NEWID())) * 80, 0),
             ROUND(RAND(CHECKSUM(NEWID())) * 4 + 6, 1),
             CASE WHEN @Hour3 BETWEEN 10 AND 16 THEN ROUND(RAND(CHECKSUM(NEWID())) * 7 + 3, 0) ELSE 0 END,
             NULL, NULL, NULL, NULL);
        
        SET @Hour3 = @Hour3 + 1;
    END
    SET @CurrentDate = DATEADD(DAY, 1, @CurrentDate);
END

-- Calculate weather-derived metrics
UPDATE [fact].[WeatherData] 
SET 
    CoolingDegreeDays = CASE WHEN Temperature > 65 THEN Temperature - 65 ELSE 0 END,
    HeatingDegreeDays = CASE WHEN Temperature < 65 THEN 65 - Temperature ELSE 0 END,
    SolarPotential = SolarIrradiance * 0.15,
    WindPotential = CASE WHEN WindSpeed > 7 AND WindSpeed < 55 THEN POWER(WindSpeed, 3) * 0.5 ELSE 0 END;

-- =============================================
-- Generate Sample Market Data
-- =============================================

SET @CurrentDate = @StartDate;

WHILE @CurrentDate <= @EndDate
BEGIN
    DECLARE @Hour4 INT = 0;
    WHILE @Hour4 < 24
    BEGIN
        INSERT INTO [fact].[MarketData] (
            MarketRegion, PricingNode, Timestamp, LMP_Price, Energy_Price, Congestion_Price, Loss_Price,
            Demand_MW, Supply_MW, Reserve_MW, Regulation_Price, Spinning_Reserve_Price, Non_Spinning_Reserve_Price,
            PriceVolatility, SupplyDemandRatio, MarketStress
        )
        VALUES 
            ('ERCOT', 'HB_HOUSTON', DATEADD(HOUR, @Hour4, @CurrentDate),
             ROUND(RAND(CHECKSUM(NEWID())) * 80 + 20, 2), -- LMP Price $20-100
             ROUND(RAND(CHECKSUM(NEWID())) * 70 + 15, 2), -- Energy Price
             ROUND(RAND(CHECKSUM(NEWID())) * 10 - 5, 2), -- Congestion Price
             ROUND(RAND(CHECKSUM(NEWID())) * 5 + 2, 2), -- Loss Price
             ROUND(RAND(CHECKSUM(NEWID())) * 10000 + 45000, 0), -- Demand MW
             ROUND(RAND(CHECKSUM(NEWID())) * 8000 + 47000, 0), -- Supply MW
             ROUND(RAND(CHECKSUM(NEWID())) * 3000 + 2000, 0), -- Reserve MW
             ROUND(RAND(CHECKSUM(NEWID())) * 20 + 10, 2), -- Regulation Price
             ROUND(RAND(CHECKSUM(NEWID())) * 15 + 8, 2), -- Spinning Reserve Price
             ROUND(RAND(CHECKSUM(NEWID())) * 10 + 5, 2), -- Non-Spinning Reserve Price
             NULL, NULL, NULL), -- Will be calculated
            
            ('ERCOT', 'HB_NORTH', DATEADD(HOUR, @Hour4, @CurrentDate),
             ROUND(RAND(CHECKSUM(NEWID())) * 75 + 25, 2),
             ROUND(RAND(CHECKSUM(NEWID())) * 65 + 20, 2),
             ROUND(RAND(CHECKSUM(NEWID())) * 8 - 4, 2),
             ROUND(RAND(CHECKSUM(NEWID())) * 4 + 3, 2),
             ROUND(RAND(CHECKSUM(NEWID())) * 8000 + 35000, 0),
             ROUND(RAND(CHECKSUM(NEWID())) * 6000 + 37000, 0),
             ROUND(RAND(CHECKSUM(NEWID())) * 2500 + 1800, 0),
             ROUND(RAND(CHECKSUM(NEWID())) * 18 + 12, 2),
             ROUND(RAND(CHECKSUM(NEWID())) * 12 + 10, 2),
             ROUND(RAND(CHECKSUM(NEWID())) * 8 + 6, 2),
             NULL, NULL, NULL);
        
        SET @Hour4 = @Hour4 + 1;
    END
    SET @CurrentDate = DATEADD(DAY, 1, @CurrentDate);
END

-- Calculate market-derived metrics
UPDATE [fact].[MarketData] 
SET 
    PriceVolatility = ABS(LMP_Price - 50) / 50,
    SupplyDemandRatio = Supply_MW / Demand_MW,
    MarketStress = CASE 
        WHEN LMP_Price > 100 OR Reserve_MW < 1000 THEN 'HIGH'
        WHEN LMP_Price > 75 OR Reserve_MW < 2000 THEN 'MEDIUM'
        ELSE 'LOW'
    END;

-- =============================================
-- Generate Sample Renewable Generation Data
-- =============================================

-- Solar Generation Data
SET @CurrentDate = @StartDate;

WHILE @CurrentDate <= @EndDate
BEGIN
    DECLARE @Hour5 INT = 0;
    WHILE @Hour5 < 24
    BEGIN
        INSERT INTO [fact].[SolarGeneration] (
            SolarFarmID, Timestamp, ActualGeneration_MW, ForecastGeneration_MW,
            SolarIrradiance, PanelTemperature, Efficiency, Availability,
            CapacityFactor, PerformanceRatio, WeatherImpact, QualityScore, Status
        )
        SELECT 
            'SOLAR001',
            DATEADD(HOUR, @Hour5, @CurrentDate),
            CASE 
                WHEN @Hour5 BETWEEN 6 AND 18 THEN ROUND(RAND(CHECKSUM(NEWID())) * 80 + 20, 2)
                ELSE 0
            END,
            CASE 
                WHEN @Hour5 BETWEEN 6 AND 18 THEN ROUND(RAND(CHECKSUM(NEWID())) * 85 + 15, 2)
                ELSE 0
            END,
            w.SolarIrradiance,
            ROUND(RAND(CHECKSUM(NEWID())) * 20 + 70, 1), -- Panel Temperature
            ROUND(RAND(CHECKSUM(NEWID())) * 0.1 + 0.85, 3), -- Efficiency
            ROUND(RAND(CHECKSUM(NEWID())) * 0.05 + 0.95, 3), -- Availability
            NULL, NULL, NULL, NULL, 'OPERATIONAL'
        FROM [fact].[WeatherData] w
        WHERE w.StationID = 'WS001' 
            AND w.ObservationTime = DATEADD(HOUR, @Hour5, @CurrentDate);
        
        SET @Hour5 = @Hour5 + 1;
    END
    SET @CurrentDate = DATEADD(DAY, 1, @CurrentDate);
END

-- Calculate solar-derived metrics
UPDATE s
SET 
    CapacityFactor = ActualGeneration_MW / 100, -- Assuming 100MW capacity
    PerformanceRatio = CASE WHEN SolarIrradiance > 0 THEN ActualGeneration_MW / (100 * (SolarIrradiance / 1000)) ELSE 0 END,
    WeatherImpact = CASE WHEN w.CloudCover > 50 THEN 0.7 WHEN w.CloudCover > 25 THEN 0.85 ELSE 1.0 END,
    QualityScore = (s.Efficiency * 0.4) + (s.Availability * 0.3) + (CASE WHEN SolarIrradiance > 0 THEN ActualGeneration_MW / (100 * (SolarIrradiance / 1000)) ELSE 0 END * 0.3)
FROM [fact].[SolarGeneration] s
LEFT JOIN [fact].[WeatherData] w ON s.Timestamp = w.ObservationTime AND w.StationID = 'WS001';

-- Wind Generation Data
SET @CurrentDate = @StartDate;

WHILE @CurrentDate <= @EndDate
BEGIN
    DECLARE @Hour6 INT = 0;
    WHILE @Hour6 < 24
    BEGIN
        INSERT INTO [fact].[WindGeneration] (
            WindFarmID, Timestamp, ActualGeneration_MW, ForecastGeneration_MW,
            WindSpeed, WindDirection, AirDensity, Availability, TurbinesOnline,
            CapacityFactor, WindEfficiency, TurbineUtilization, GenerationVariability, Status
        )
        SELECT 
            'WIND001',
            DATEADD(HOUR, @Hour6, @CurrentDate),
            CASE 
                WHEN w.WindSpeed > 7 AND w.WindSpeed < 55 THEN ROUND(POWER(w.WindSpeed, 3) * 0.02, 2)
                ELSE 0
            END,
            CASE 
                WHEN w.WindSpeed > 7 AND w.WindSpeed < 55 THEN ROUND(POWER(w.WindSpeed, 3) * 0.022, 2)
                ELSE 0
            END,
            w.WindSpeed,
            w.WindDirection,
            ROUND(RAND(CHECKSUM(NEWID())) * 0.1 + 1.2, 4), -- Air Density
            ROUND(RAND(CHECKSUM(NEWID())) * 0.05 + 0.92, 3), -- Availability
            ROUND(RAND(CHECKSUM(NEWID())) * 5 + 45, 0), -- Turbines Online (out of 50)
            NULL, NULL, NULL, NULL, 'OPERATIONAL'
        FROM [fact].[WeatherData] w
        WHERE w.StationID = 'WS001' 
            AND w.ObservationTime = DATEADD(HOUR, @Hour6, @CurrentDate);
        
        SET @Hour6 = @Hour6 + 1;
    END
    SET @CurrentDate = DATEADD(DAY, 1, @CurrentDate);
END

-- Calculate wind-derived metrics
UPDATE [fact].[WindGeneration]
SET 
    CapacityFactor = ActualGeneration_MW / 150, -- Assuming 150MW capacity
    WindEfficiency = CASE WHEN WindSpeed > 0 THEN ActualGeneration_MW / (POWER(WindSpeed, 3) * 0.5 * TurbinesOnline * 0.001) ELSE 0 END,
    TurbineUtilization = TurbinesOnline / 50.0, -- 50 total turbines
    GenerationVariability = CASE WHEN ForecastGeneration_MW > 0 THEN ABS(ActualGeneration_MW - ForecastGeneration_MW) / ForecastGeneration_MW ELSE 0 END;

-- =============================================
-- Generate Sample Battery Storage Data
-- =============================================

SET @CurrentDate = @StartDate;

WHILE @CurrentDate <= @EndDate
BEGIN
    DECLARE @Hour7 INT = 0;
    WHILE @Hour7 < 24
    BEGIN
        INSERT INTO [fact].[BatteryStorage] (
            BatterySystemID, Timestamp, StateOfCharge, ChargingPower_MW, DischargingPower_MW,
            Efficiency, Temperature, CycleCount, HealthStatus,
            AvailableCapacity_MWh, AvailableDischarge_MWh, RoundTripEfficiency, DegradationRate,
            ChargeLevel, OperationMode
        )
        VALUES 
            ('BAT001', DATEADD(HOUR, @Hour7, @CurrentDate),
             ROUND(RAND(CHECKSUM(NEWID())) * 0.8 + 0.1, 3), -- State of Charge 10-90%
             CASE WHEN RAND(CHECKSUM(NEWID())) > 0.5 THEN ROUND(RAND(CHECKSUM(NEWID())) * 20, 2) ELSE 0 END, -- Charging Power
             CASE WHEN RAND(CHECKSUM(NEWID())) > 0.5 THEN ROUND(RAND(CHECKSUM(NEWID())) * 25, 2) ELSE 0 END, -- Discharging Power
             ROUND(RAND(CHECKSUM(NEWID())) * 0.05 + 0.92, 3), -- Efficiency
             ROUND(RAND(CHECKSUM(NEWID())) * 15 + 20, 1), -- Temperature
             ROUND(RAND(CHECKSUM(NEWID())) * 100 + 500, 0), -- Cycle Count
             ROUND(RAND(CHECKSUM(NEWID())) * 0.1 + 0.9, 3), -- Health Status
             NULL, NULL, NULL, NULL, NULL, NULL); -- Will be calculated
        
        SET @Hour7 = @Hour7 + 1;
    END
    SET @CurrentDate = DATEADD(DAY, 1, @CurrentDate);
END

-- Calculate battery-derived metrics
UPDATE [fact].[BatteryStorage]
SET 
    AvailableCapacity_MWh = 100 * (1 - StateOfCharge), -- Assuming 100MWh capacity
    AvailableDischarge_MWh = 100 * StateOfCharge,
    RoundTripEfficiency = Efficiency * Efficiency,
    DegradationRate = CASE WHEN CycleCount > 0 THEN (1 - HealthStatus) / CycleCount ELSE 0 END,
    ChargeLevel = CASE 
        WHEN StateOfCharge > 0.9 THEN 'FULL'
        WHEN StateOfCharge > 0.2 THEN 'AVAILABLE'
        WHEN StateOfCharge > 0.1 THEN 'LOW'
        ELSE 'CRITICAL'
    END,
    OperationMode = CASE 
        WHEN ChargingPower_MW > 0 THEN 'CHARGING'
        WHEN DischargingPower_MW > 0 THEN 'DISCHARGING'
        ELSE 'IDLE'
    END;

-- =============================================
-- Generate Sample Sustainability Metrics
-- =============================================

-- Generate monthly sustainability data for the past year
DECLARE @Year INT = YEAR(GETDATE());
DECLARE @Month INT = 1;

WHILE @Month <= 12
BEGIN
    INSERT INTO [fact].[SustainabilityMetrics] (
        ReportYear, ReportMonth, EnergySource, TotalGeneration_MW, EmissionFactor_CO2_per_MWh,
        CO2_Emissions_Tons, GenerationMixPercent, RenewablePercent, CarbonIntensity,
        EnvironmentalScore, SustainabilityRating
    )
    VALUES 
        (@Year, @Month, 'FOSSIL', 
         ROUND(RAND(CHECKSUM(NEWID())) * 50000 + 100000, 0), 0.85,
         NULL, NULL, 0, NULL, 1, NULL),
        (@Year, @Month, 'SOLAR', 
         ROUND(RAND(CHECKSUM(NEWID())) * 15000 + 5000, 0), 0.05,
         NULL, NULL, NULL, NULL, 9, NULL),
        (@Year, @Month, 'WIND', 
         ROUND(RAND(CHECKSUM(NEWID())) * 20000 + 8000, 0), 0.02,
         NULL, NULL, NULL, NULL, 10, NULL),
        (@Year, @Month, 'HYDRO', 
         ROUND(RAND(CHECKSUM(NEWID())) * 8000 + 2000, 0), 0.01,
         NULL, NULL, NULL, NULL, 8, NULL);
    
    SET @Month = @Month + 1;
END

-- Calculate sustainability-derived metrics
WITH TotalGeneration AS (
    SELECT 
        ReportYear, ReportMonth,
        SUM(TotalGeneration_MW) as TotalGen
    FROM [fact].[SustainabilityMetrics]
    GROUP BY ReportYear, ReportMonth
)
UPDATE s
SET 
    CO2_Emissions_Tons = s.TotalGeneration_MW * s.EmissionFactor_CO2_per_MWh,
    GenerationMixPercent = s.TotalGeneration_MW / t.TotalGen,
    RenewablePercent = CASE WHEN s.EnergySource != 'FOSSIL' THEN s.TotalGeneration_MW / t.TotalGen ELSE 0 END,
    CarbonIntensity = s.EmissionFactor_CO2_per_MWh,
    SustainabilityRating = CASE 
        WHEN s.EnergySource = 'FOSSIL' THEN 'POOR'
        WHEN s.EnergySource IN ('SOLAR', 'WIND') THEN 'EXCELLENT'
        ELSE 'GOOD'
    END
FROM [fact].[SustainabilityMetrics] s
INNER JOIN TotalGeneration t ON s.ReportYear = t.ReportYear AND s.ReportMonth = t.ReportMonth;

PRINT 'Sample data generation completed successfully.';
PRINT 'Generated data includes:';
PRINT '- 10 Customers with meters';
PRINT '- 30 days of hourly smart meter readings';
PRINT '- 30 days of 15-minute grid operations data';
PRINT '- 30 days of hourly weather data';
PRINT '- 30 days of hourly market data';
PRINT '- 30 days of hourly renewable generation data';
PRINT '- 30 days of hourly battery storage data';
PRINT '- 12 months of sustainability metrics';