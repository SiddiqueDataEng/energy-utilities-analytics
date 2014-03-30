using System;
using System.Data;
using System.Data.SqlClient;
using System.Collections.Generic;
using System.Linq;
using System.Text.Json;
using Microsoft.SqlServer.Dts.Pipeline.Wrapper;
using Microsoft.SqlServer.Dts.Runtime.Wrapper;

namespace EnergyUtilitiesAnalytics.Components
{
    /// <summary>
    /// Advanced Smart Grid Analytics Component for SSIS
    /// Handles smart meter data processing, demand forecasting, and grid optimization
    /// </summary>
    public class SmartGridAnalyzer : IDTSComponentMetaData100
    {
        private IDTSComponentMetaData100 componentMetaData;
        private IDTSVirtualInput100 virtualInput;
        private IDTSOutput100 output;

        public SmartGridAnalyzer()
        {
            // Initialize component
        }

        /// <summary>
        /// Smart Meter Data Processor for real-time energy consumption analysis
        /// </summary>
        public class SmartMeterProcessor
        {
            private readonly string connectionString;
            private readonly double anomalyThreshold = 2.5; // Standard deviations

            public SmartMeterProcessor(string connString)
            {
                connectionString = connString;
            }

            public SmartMeterAnalysisResult ProcessMeterData(SmartMeterReading reading)
            {
                var result = new SmartMeterAnalysisResult
                {
                    MeterReading = reading,
                    ProcessingTimestamp = DateTime.Now,
                    QualityFlags = new List<DataQualityFlag>(),
                    Anomalies = new List<AnomalyDetection>(),
                    DemandClassification = DemandType.Normal
                };

                try
                {
                    // Data quality validation
                    ValidateReadingQuality(reading, result);
                    
                    // Anomaly detection
                    DetectAnomalies(reading, result);
                    
                    // Demand pattern analysis
                    AnalyzeDemandPattern(reading, result);
                    
                    // Load forecasting
                    CalculateLoadForecast(reading, result);
                    
                    // Grid impact assessment
                    AssessGridImpact(reading, result);
                }
                catch (Exception ex)
                {
                    result.ProcessingError = ex.Message;
                    result.QualityFlags.Add(new DataQualityFlag
                    {
                        FlagType = QualityFlagType.ProcessingError,
                        Message = ex.Message,
                        Severity = QualitySeverity.Critical
                    });
                }

                return result;
            }

            private void ValidateReadingQuality(SmartMeterReading reading, SmartMeterAnalysisResult result)
            {
                // Check for missing or invalid data
                if (reading.EnergyConsumption < 0)
                {
                    result.QualityFlags.Add(new DataQualityFlag
                    {
                        FlagType = QualityFlagType.InvalidValue,
                        Message = "Negative energy consumption detected",
                        Severity = QualitySeverity.High
                    });
                }

                if (reading.Voltage < 110 || reading.Voltage > 250)
                {
                    result.QualityFlags.Add(new DataQualityFlag
                    {
                        FlagType = QualityFlagType.OutOfRange,
                        Message = $"Voltage reading {reading.Voltage}V outside normal range",
                        Severity = QualitySeverity.Medium
                    });
                }

                if (reading.PowerFactor < 0.8 || reading.PowerFactor > 1.0)
                {
                    result.QualityFlags.Add(new DataQualityFlag
                    {
                        FlagType = QualityFlagType.OutOfRange,
                        Message = $"Power factor {reading.PowerFactor} outside acceptable range",
                        Severity = QualitySeverity.Medium
                    });
                }

                // Check reading timestamp
                var timeDiff = Math.Abs((DateTime.Now - reading.ReadingTimestamp).TotalMinutes);
                if (timeDiff > 60) // More than 1 hour old
                {
                    result.QualityFlags.Add(new DataQualityFlag
                    {
                        FlagType = QualityFlagType.StaleData,
                        Message = $"Reading is {timeDiff:F0} minutes old",
                        Severity = QualitySeverity.Low
                    });
                }
            }

            private void DetectAnomalies(SmartMeterReading reading, SmartMeterAnalysisResult result)
            {
                using (var connection = new SqlConnection(connectionString))
                {
                    connection.Open();
                    
                    // Get historical statistics for this meter
                    var stats = GetMeterStatistics(connection, reading.MeterID, reading.ReadingTimestamp);
                    
                    // Consumption anomaly detection
                    if (stats.AvgConsumption > 0)
                    {
                        var zScore = Math.Abs(reading.EnergyConsumption - stats.AvgConsumption) / stats.StdDevConsumption;
                        if (zScore > anomalyThreshold)
                        {
                            result.Anomalies.Add(new AnomalyDetection
                            {
                                AnomalyType = AnomalyType.ConsumptionSpike,
                                Severity = zScore > 4 ? AnomalySeverity.Critical : AnomalySeverity.High,
                                Description = $"Consumption {reading.EnergyConsumption:F2} kWh is {zScore:F1} standard deviations from normal",
                                ZScore = zScore,
                                ExpectedValue = stats.AvgConsumption,
                                ActualValue = reading.EnergyConsumption
                            });
                        }
                    }

                    // Voltage anomaly detection
                    if (stats.AvgVoltage > 0)
                    {
                        var voltageDeviation = Math.Abs(reading.Voltage - stats.AvgVoltage) / stats.AvgVoltage;
                        if (voltageDeviation > 0.1) // 10% deviation
                        {
                            result.Anomalies.Add(new AnomalyDetection
                            {
                                AnomalyType = AnomalyType.VoltageAnomaly,
                                Severity = voltageDeviation > 0.2 ? AnomalySeverity.High : AnomalySeverity.Medium,
                                Description = $"Voltage {reading.Voltage:F1}V deviates {voltageDeviation:P1} from normal",
                                ExpectedValue = stats.AvgVoltage,
                                ActualValue = reading.Voltage
                            });
                        }
                    }

                    // Power quality issues
                    if (reading.PowerFactor < 0.9)
                    {
                        result.Anomalies.Add(new AnomalyDetection
                        {
                            AnomalyType = AnomalyType.PowerQuality,
                            Severity = reading.PowerFactor < 0.85 ? AnomalySeverity.High : AnomalySeverity.Medium,
                            Description = $"Poor power factor: {reading.PowerFactor:F3}",
                            ActualValue = reading.PowerFactor
                        });
                    }
                }
            }

            private void AnalyzeDemandPattern(SmartMeterReading reading, SmartMeterAnalysisResult result)
            {
                var hour = reading.ReadingTimestamp.Hour;
                var dayOfWeek = reading.ReadingTimestamp.DayOfWeek;
                
                // Classify demand based on time patterns
                if (dayOfWeek == DayOfWeek.Saturday || dayOfWeek == DayOfWeek.Sunday)
                {
                    result.DemandClassification = DemandType.Weekend;
                }
                else if (hour >= 6 && hour <= 9) // Morning peak
                {
                    result.DemandClassification = DemandType.MorningPeak;
                }
                else if (hour >= 17 && hour <= 21) // Evening peak
                {
                    result.DemandClassification = DemandType.EveningPeak;
                }
                else if (hour >= 22 || hour <= 5) // Off-peak
                {
                    result.DemandClassification = DemandType.OffPeak;
                }
                else
                {
                    result.DemandClassification = DemandType.Normal;
                }

                // Calculate demand intensity
                result.DemandIntensity = CalculateDemandIntensity(reading);
            }

            private void CalculateLoadForecast(SmartMeterReading reading, SmartMeterAnalysisResult result)
            {
                using (var connection = new SqlConnection(connectionString))
                {
                    connection.Open();
                    
                    // Get recent consumption patterns
                    var recentReadings = GetRecentReadings(connection, reading.MeterID, 24); // Last 24 hours
                    
                    if (recentReadings.Count >= 12) // Need at least 12 readings for forecast
                    {
                        // Simple moving average forecast
                        var avgConsumption = recentReadings.Average(r => r.EnergyConsumption);
                        var trend = CalculateTrend(recentReadings);
                        
                        result.NextHourForecast = avgConsumption + trend;
                        result.Next24HourForecast = avgConsumption * 24 + (trend * 24);
                        
                        // Confidence interval based on historical variance
                        var variance = recentReadings.Select(r => Math.Pow(r.EnergyConsumption - avgConsumption, 2)).Average();
                        var stdDev = Math.Sqrt(variance);
                        
                        result.ForecastConfidenceInterval = stdDev * 1.96; // 95% confidence interval
                    }
                }
            }

            private void AssessGridImpact(SmartMeterReading reading, SmartMeterAnalysisResult result)
            {
                // Calculate grid impact metrics
                result.GridImpactScore = CalculateGridImpactScore(reading);
                
                // Determine if load balancing is needed
                if (result.GridImpactScore > 80)
                {
                    result.LoadBalancingRecommendation = "High impact - consider load shedding";
                }
                else if (result.GridImpactScore > 60)
                {
                    result.LoadBalancingRecommendation = "Medium impact - monitor closely";
                }
                else
                {
                    result.LoadBalancingRecommendation = "Normal operation";
                }
            }

            private MeterStatistics GetMeterStatistics(SqlConnection connection, string meterID, DateTime timestamp)
            {
                var query = @"
                    SELECT 
                        AVG(EnergyConsumption) as AvgConsumption,
                        STDEV(EnergyConsumption) as StdDevConsumption,
                        AVG(Voltage) as AvgVoltage,
                        STDEV(Voltage) as StdDevVoltage,
                        COUNT(*) as ReadingCount
                    FROM Energy.Smart_Meter_Readings 
                    WHERE MeterID = @MeterID 
                      AND ReadingTimestamp >= @StartDate 
                      AND ReadingTimestamp < @EndDate
                      AND DATEPART(HOUR, ReadingTimestamp) = @Hour";

                using (var command = new SqlCommand(query, connection))
                {
                    command.Parameters.AddWithValue("@MeterID", meterID);
                    command.Parameters.AddWithValue("@StartDate", timestamp.AddDays(-30));
                    command.Parameters.AddWithValue("@EndDate", timestamp);
                    command.Parameters.AddWithValue("@Hour", timestamp.Hour);

                    using (var reader = command.ExecuteReader())
                    {
                        if (reader.Read())
                        {
                            return new MeterStatistics
                            {
                                AvgConsumption = reader.IsDBNull("AvgConsumption") ? 0 : reader.GetDouble("AvgConsumption"),
                                StdDevConsumption = reader.IsDBNull("StdDevConsumption") ? 0 : reader.GetDouble("StdDevConsumption"),
                                AvgVoltage = reader.IsDBNull("AvgVoltage") ? 0 : reader.GetDouble("AvgVoltage"),
                                StdDevVoltage = reader.IsDBNull("StdDevVoltage") ? 0 : reader.GetDouble("StdDevVoltage"),
                                ReadingCount = reader.GetInt32("ReadingCount")
                            };
                        }
                    }
                }

                return new MeterStatistics();
            }

            private List<SmartMeterReading> GetRecentReadings(SqlConnection connection, string meterID, int hours)
            {
                var readings = new List<SmartMeterReading>();
                var query = @"
                    SELECT TOP (@Hours) MeterID, ReadingTimestamp, EnergyConsumption, Voltage, PowerFactor
                    FROM Energy.Smart_Meter_Readings 
                    WHERE MeterID = @MeterID 
                      AND ReadingTimestamp >= @StartTime
                    ORDER BY ReadingTimestamp DESC";

                using (var command = new SqlCommand(query, connection))
                {
                    command.Parameters.AddWithValue("@MeterID", meterID);
                    command.Parameters.AddWithValue("@Hours", hours);
                    command.Parameters.AddWithValue("@StartTime", DateTime.Now.AddHours(-hours));

                    using (var reader = command.ExecuteReader())
                    {
                        while (reader.Read())
                        {
                            readings.Add(new SmartMeterReading
                            {
                                MeterID = reader.GetString("MeterID"),
                                ReadingTimestamp = reader.GetDateTime("ReadingTimestamp"),
                                EnergyConsumption = reader.GetDouble("EnergyConsumption"),
                                Voltage = reader.GetDouble("Voltage"),
                                PowerFactor = reader.GetDouble("PowerFactor")
                            });
                        }
                    }
                }

                return readings;
            }

            private double CalculateTrend(List<SmartMeterReading> readings)
            {
                if (readings.Count < 2) return 0;

                // Simple linear regression for trend calculation
                var n = readings.Count;
                var sumX = 0.0;
                var sumY = 0.0;
                var sumXY = 0.0;
                var sumX2 = 0.0;

                for (int i = 0; i < n; i++)
                {
                    var x = i;
                    var y = readings[i].EnergyConsumption;
                    sumX += x;
                    sumY += y;
                    sumXY += x * y;
                    sumX2 += x * x;
                }

                var slope = (n * sumXY - sumX * sumY) / (n * sumX2 - sumX * sumX);
                return slope;
            }

            private double CalculateDemandIntensity(SmartMeterReading reading)
            {
                // Calculate demand intensity based on consumption and power quality
                var baseIntensity = reading.EnergyConsumption / 10.0; // Normalize to 0-100 scale
                var voltageAdjustment = Math.Abs(reading.Voltage - 120) / 120.0 * 10; // Voltage deviation impact
                var powerFactorAdjustment = (1.0 - reading.PowerFactor) * 20; // Power factor impact

                return Math.Min(100, baseIntensity + voltageAdjustment + powerFactorAdjustment);
            }

            private double CalculateGridImpactScore(SmartMeterReading reading)
            {
                // Calculate overall grid impact score (0-100)
                var consumptionImpact = Math.Min(50, reading.EnergyConsumption / 20.0 * 50);
                var voltageImpact = Math.Abs(reading.Voltage - 120) / 120.0 * 25;
                var powerFactorImpact = (1.0 - reading.PowerFactor) * 25;

                return consumptionImpact + voltageImpact + powerFactorImpact;
            }
        }

        /// <summary>
        /// Demand Forecasting Engine using multiple algorithms
        /// </summary>
        public class DemandForecastingEngine
        {
            private readonly string connectionString;

            public DemandForecastingEngine(string connString)
            {
                connectionString = connString;
            }

            public DemandForecast GenerateForecast(ForecastRequest request)
            {
                var forecast = new DemandForecast
                {
                    ForecastRequest = request,
                    GeneratedTimestamp = DateTime.Now,
                    ForecastPeriods = new List<ForecastPeriod>()
                };

                try
                {
                    using (var connection = new SqlConnection(connectionString))
                    {
                        connection.Open();
                        
                        // Get historical data
                        var historicalData = GetHistoricalDemandData(connection, request);
                        
                        // Apply multiple forecasting methods
                        var movingAverage = CalculateMovingAverageForecast(historicalData, request);
                        var exponentialSmoothing = CalculateExponentialSmoothingForecast(historicalData, request);
                        var seasonalForecast = CalculateSeasonalForecast(historicalData, request);
                        
                        // Combine forecasts with weights
                        forecast.ForecastPeriods = CombineForecasts(movingAverage, exponentialSmoothing, seasonalForecast);
                        
                        // Calculate confidence intervals
                        CalculateConfidenceIntervals(forecast, historicalData);
                        
                        // Add weather adjustments if available
                        ApplyWeatherAdjustments(forecast, request);
                    }
                }
                catch (Exception ex)
                {
                    forecast.ErrorMessage = ex.Message;
                }

                return forecast;
            }

            private List<HistoricalDemandData> GetHistoricalDemandData(SqlConnection connection, ForecastRequest request)
            {
                var data = new List<HistoricalDemandData>();
                var query = @"
                    SELECT 
                        ReadingTimestamp,
                        SUM(EnergyConsumption) as TotalDemand,
                        AVG(Temperature) as AvgTemperature,
                        AVG(Humidity) as AvgHumidity
                    FROM Energy.Smart_Meter_Readings smr
                    LEFT JOIN Energy.Weather_Data wd ON CAST(smr.ReadingTimestamp AS DATE) = CAST(wd.WeatherDate AS DATE)
                    WHERE ReadingTimestamp >= @StartDate
                      AND (@Region IS NULL OR smr.Region = @Region)
                    GROUP BY ReadingTimestamp, Temperature, Humidity
                    ORDER BY ReadingTimestamp";

                using (var command = new SqlCommand(query, connection))
                {
                    command.Parameters.AddWithValue("@StartDate", request.StartDate);
                    command.Parameters.AddWithValue("@Region", request.Region ?? (object)DBNull.Value);

                    using (var reader = command.ExecuteReader())
                    {
                        while (reader.Read())
                        {
                            data.Add(new HistoricalDemandData
                            {
                                Timestamp = reader.GetDateTime("ReadingTimestamp"),
                                Demand = reader.GetDouble("TotalDemand"),
                                Temperature = reader.IsDBNull("AvgTemperature") ? null : reader.GetDouble("AvgTemperature"),
                                Humidity = reader.IsDBNull("AvgHumidity") ? null : reader.GetDouble("AvgHumidity")
                            });
                        }
                    }
                }

                return data;
            }

            private List<ForecastPeriod> CalculateMovingAverageForecast(List<HistoricalDemandData> data, ForecastRequest request)
            {
                var forecast = new List<ForecastPeriod>();
                var windowSize = Math.Min(24, data.Count / 4); // Use 24-hour window or 1/4 of data

                if (data.Count < windowSize) return forecast;

                var recentData = data.TakeLast(windowSize).ToList();
                var avgDemand = recentData.Average(d => d.Demand);

                var currentTime = request.StartDate;
                for (int i = 0; i < request.ForecastHours; i++)
                {
                    forecast.Add(new ForecastPeriod
                    {
                        Timestamp = currentTime.AddHours(i),
                        ForecastedDemand = avgDemand,
                        Method = "Moving Average"
                    });
                }

                return forecast;
            }

            private List<ForecastPeriod> CalculateExponentialSmoothingForecast(List<HistoricalDemandData> data, ForecastRequest request)
            {
                var forecast = new List<ForecastPeriod>();
                if (data.Count == 0) return forecast;

                var alpha = 0.3; // Smoothing parameter
                var smoothedValue = data.First().Demand;

                // Calculate smoothed values
                foreach (var point in data)
                {
                    smoothedValue = alpha * point.Demand + (1 - alpha) * smoothedValue;
                }

                var currentTime = request.StartDate;
                for (int i = 0; i < request.ForecastHours; i++)
                {
                    forecast.Add(new ForecastPeriod
                    {
                        Timestamp = currentTime.AddHours(i),
                        ForecastedDemand = smoothedValue,
                        Method = "Exponential Smoothing"
                    });
                }

                return forecast;
            }

            private List<ForecastPeriod> CalculateSeasonalForecast(List<HistoricalDemandData> data, ForecastRequest request)
            {
                var forecast = new List<ForecastPeriod>();
                
                // Group data by hour of day to identify seasonal patterns
                var hourlyPatterns = data
                    .GroupBy(d => d.Timestamp.Hour)
                    .ToDictionary(g => g.Key, g => g.Average(d => d.Demand));

                var currentTime = request.StartDate;
                for (int i = 0; i < request.ForecastHours; i++)
                {
                    var forecastTime = currentTime.AddHours(i);
                    var hour = forecastTime.Hour;
                    var seasonalDemand = hourlyPatterns.ContainsKey(hour) ? hourlyPatterns[hour] : data.Average(d => d.Demand);

                    forecast.Add(new ForecastPeriod
                    {
                        Timestamp = forecastTime,
                        ForecastedDemand = seasonalDemand,
                        Method = "Seasonal"
                    });
                }

                return forecast;
            }

            private List<ForecastPeriod> CombineForecasts(params List<ForecastPeriod>[] forecasts)
            {
                var combined = new List<ForecastPeriod>();
                var validForecasts = forecasts.Where(f => f.Count > 0).ToArray();
                
                if (validForecasts.Length == 0) return combined;

                var maxPeriods = validForecasts.Max(f => f.Count);
                
                for (int i = 0; i < maxPeriods; i++)
                {
                    var timestamp = validForecasts[0][i].Timestamp;
                    var weightedSum = 0.0;
                    var totalWeight = 0.0;

                    // Assign weights: Moving Average (30%), Exponential Smoothing (40%), Seasonal (30%)
                    var weights = new[] { 0.3, 0.4, 0.3 };
                    
                    for (int j = 0; j < validForecasts.Length && j < weights.Length; j++)
                    {
                        if (i < validForecasts[j].Count)
                        {
                            weightedSum += validForecasts[j][i].ForecastedDemand * weights[j];
                            totalWeight += weights[j];
                        }
                    }

                    combined.Add(new ForecastPeriod
                    {
                        Timestamp = timestamp,
                        ForecastedDemand = totalWeight > 0 ? weightedSum / totalWeight : 0,
                        Method = "Combined"
                    });
                }

                return combined;
            }

            private void CalculateConfidenceIntervals(DemandForecast forecast, List<HistoricalDemandData> historicalData)
            {
                if (historicalData.Count < 2) return;

                var variance = historicalData.Select(d => d.Demand).Variance();
                var stdDev = Math.Sqrt(variance);

                foreach (var period in forecast.ForecastPeriods)
                {
                    period.ConfidenceLower = period.ForecastedDemand - (1.96 * stdDev); // 95% CI
                    period.ConfidenceUpper = period.ForecastedDemand + (1.96 * stdDev);
                }
            }

            private void ApplyWeatherAdjustments(DemandForecast forecast, ForecastRequest request)
            {
                // Apply weather-based adjustments to forecast
                foreach (var period in forecast.ForecastPeriods)
                {
                    // Temperature adjustment (simplified model)
                    if (request.ExpectedTemperature.HasValue)
                    {
                        var tempAdjustment = CalculateTemperatureAdjustment(request.ExpectedTemperature.Value);
                        period.ForecastedDemand *= tempAdjustment;
                        period.WeatherAdjusted = true;
                    }
                }
            }

            private double CalculateTemperatureAdjustment(double temperature)
            {
                // Simplified temperature adjustment model
                // Assumes higher demand for heating (< 60°F) and cooling (> 75°F)
                if (temperature < 60)
                {
                    return 1.0 + (60 - temperature) * 0.02; // 2% increase per degree below 60°F
                }
                else if (temperature > 75)
                {
                    return 1.0 + (temperature - 75) * 0.03; // 3% increase per degree above 75°F
                }
                return 1.0; // No adjustment for comfortable temperatures
            }
        }
    }

    // Supporting data structures
    public class SmartMeterReading
    {
        public string MeterID { get; set; }
        public DateTime ReadingTimestamp { get; set; }
        public double EnergyConsumption { get; set; }
        public double Voltage { get; set; }
        public double Current { get; set; }
        public double PowerFactor { get; set; }
        public string CustomerID { get; set; }
        public string Region { get; set; }
    }

    public class SmartMeterAnalysisResult
    {
        public SmartMeterReading MeterReading { get; set; }
        public DateTime ProcessingTimestamp { get; set; }
        public List<DataQualityFlag> QualityFlags { get; set; }
        public List<AnomalyDetection> Anomalies { get; set; }
        public DemandType DemandClassification { get; set; }
        public double DemandIntensity { get; set; }
        public double NextHourForecast { get; set; }
        public double Next24HourForecast { get; set; }
        public double ForecastConfidenceInterval { get; set; }
        public double GridImpactScore { get; set; }
        public string LoadBalancingRecommendation { get; set; }
        public string ProcessingError { get; set; }
    }

    public class DataQualityFlag
    {
        public QualityFlagType FlagType { get; set; }
        public string Message { get; set; }
        public QualitySeverity Severity { get; set; }
    }

    public class AnomalyDetection
    {
        public AnomalyType AnomalyType { get; set; }
        public AnomalySeverity Severity { get; set; }
        public string Description { get; set; }
        public double? ZScore { get; set; }
        public double? ExpectedValue { get; set; }
        public double ActualValue { get; set; }
    }

    public class MeterStatistics
    {
        public double AvgConsumption { get; set; }
        public double StdDevConsumption { get; set; }
        public double AvgVoltage { get; set; }
        public double StdDevVoltage { get; set; }
        public int ReadingCount { get; set; }
    }

    public class DemandForecast
    {
        public ForecastRequest ForecastRequest { get; set; }
        public DateTime GeneratedTimestamp { get; set; }
        public List<ForecastPeriod> ForecastPeriods { get; set; }
        public string ErrorMessage { get; set; }
    }

    public class ForecastRequest
    {
        public DateTime StartDate { get; set; }
        public int ForecastHours { get; set; }
        public string Region { get; set; }
        public double? ExpectedTemperature { get; set; }
        public double? ExpectedHumidity { get; set; }
    }

    public class ForecastPeriod
    {
        public DateTime Timestamp { get; set; }
        public double ForecastedDemand { get; set; }
        public double ConfidenceLower { get; set; }
        public double ConfidenceUpper { get; set; }
        public string Method { get; set; }
        public bool WeatherAdjusted { get; set; }
    }

    public class HistoricalDemandData
    {
        public DateTime Timestamp { get; set; }
        public double Demand { get; set; }
        public double? Temperature { get; set; }
        public double? Humidity { get; set; }
    }

    public enum QualityFlagType
    {
        InvalidValue,
        OutOfRange,
        StaleData,
        ProcessingError
    }

    public enum QualitySeverity
    {
        Low,
        Medium,
        High,
        Critical
    }

    public enum AnomalyType
    {
        ConsumptionSpike,
        VoltageAnomaly,
        PowerQuality,
        FrequencyDeviation
    }

    public enum AnomalySeverity
    {
        Low,
        Medium,
        High,
        Critical
    }

    public enum DemandType
    {
        OffPeak,
        Normal,
        MorningPeak,
        EveningPeak,
        Weekend
    }

    // Extension methods
    public static class Extensions
    {
        public static double Variance(this IEnumerable<double> values)
        {
            var avg = values.Average();
            return values.Average(v => Math.Pow(v - avg, 2));
        }
    }
}