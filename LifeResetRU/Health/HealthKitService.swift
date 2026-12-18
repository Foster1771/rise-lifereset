import Foundation
#if HEALTHKIT_ENABLED
import HealthKit
#endif

/// Источник данных о здоровье.
///
/// Протокол не зависит от HealthKit: реализация в `HealthKitService` доступна
/// только при сборке с флагом `HEALTHKIT_ENABLED` (нужен entitlement
/// `com.apple.developer.healthkit`). В остальных сборках работает заглушка.
protocol HealthDataSource: AnyObject {
    /// Доступен ли источник на устройстве (HealthKit доступен не везде).
    func isAvailable() -> Bool
    /// Запрашивает разрешение только на чтение.
    func requestAuthorization() async throws
    /// Шаги за день.
    func steps(for date: Date) async -> Int
    /// Активные ккал за день.
    func activeEnergy(for date: Date) async -> Double
    /// Базовый расход за день.
    func restingEnergy(for date: Date) async -> Double
    /// Последний вес (кг).
    func bodyMass(latest: Date?) async -> Double?
    /// Последний рост (см).
    func height(latest: Date?) async -> Double?
    /// Отрезки сна за ночь (по стадиям).
    func sleepSamples(for date: Date) async -> [SleepStageSample]
    /// Статус разрешения.
    func authorizationStatus() async -> HealthAuthStatus
}

/// Ошибки чтения данных Здоровья.
enum HealthKitError: Error {
    case unavailable(String)
    case denied
    case failed(String)

    /// Текст ошибки для интерфейса.
    var message: String {
        switch self {
        case .unavailable(let reason): return reason
        case .denied: return "Доступ к «Здоровью» не выдан."
        case .failed(let reason): return reason
        }
    }
}

/// Реализация источника данных.
///
/// Настоящая реализация читает Apple Health и собирается только с флагом
/// `HEALTHKIT_ENABLED` (нужен entitlement `com.apple.developer.healthkit`).
/// Без флага — честная заглушка: приложение работает в полностью ручном режиме.
final class HealthKitService: HealthDataSource {

    #if HEALTHKIT_ENABLED
    private let store = HKHealthStore()
    #endif

    // MARK: - Доступность

    func isAvailable() -> Bool {
        #if HEALTHKIT_ENABLED
        return HKHealthStore.isHealthDataAvailable()
        #else
        return false
        #endif
    }

    // MARK: - Разрешения

    func requestAuthorization() async throws {
        #if HEALTHKIT_ENABLED
        let types: Set<HKObjectType> = [
            HKQuantityType(.stepCount),
            HKQuantityType(.activeEnergyBurned),
            HKQuantityType(.restingEnergyBurned),
            HKQuantityType(.bodyMass),
            HKQuantityType(.height),
            HKCategoryType(.sleepAnalysis)
        ]
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitError.unavailable("HealthKit недоступен на этом устройстве.")
        }
        do {
            try await store.requestAuthorization(toShare: [], read: types)
        } catch let error as HKError where error.code == .errorAuthorizationDenied {
            throw HealthKitError.denied
        } catch {
            // В том числе отсутствие entitlement com.apple.developer.healthkit.
            throw HealthKitError.unavailable("Нет доступа к Здоровью: \(error.localizedDescription)")
        }
        #else
        throw HealthKitError.unavailable("Автозагрузка из «Здоровья» в этой сборке недоступна. Введи показатели вручную.")
        #endif
    }

    func authorizationStatus() async -> HealthAuthStatus {
        #if HEALTHKIT_ENABLED
        guard HKHealthStore.isHealthDataAvailable() else { return .unavailable }
        let status = store.authorizationStatus(for: HKQuantityType(.stepCount))
        switch status {
        case .notDetermined: return .notDetermined
        case .sharingDenied: return .denied
        case .sharingAuthorized: return .partiallyAuthorized
        @unknown default: return .notDetermined
        }
        #else
        return .unavailable
        #endif
    }

    // MARK: - Показатели

    func steps(for date: Date) async -> Int {
        #if HEALTHKIT_ENABLED
        let value = await quantitySum(.stepCount, unit: .count(), date: date)
        return Int(value.rounded())
        #else
        return 0
        #endif
    }

    func activeEnergy(for date: Date) async -> Double {
        #if HEALTHKIT_ENABLED
        return await quantitySum(.activeEnergyBurned, unit: .kilocalorie(), date: date)
        #else
        return 0
        #endif
    }

    func restingEnergy(for date: Date) async -> Double {
        #if HEALTHKIT_ENABLED
        return await quantitySum(.restingEnergyBurned, unit: .kilocalorie(), date: date)
        #else
        return 0
        #endif
    }

    func bodyMass(latest: Date?) async -> Double? {
        #if HEALTHKIT_ENABLED
        return await latestQuantity(.bodyMass, unit: .gramUnit(with: .kilo), date: latest)
        #else
        return nil
        #endif
    }

    func height(latest: Date?) async -> Double? {
        #if HEALTHKIT_ENABLED
        return await latestQuantity(.height, unit: .meterUnit(with: .centi), date: latest)
        #else
        return nil
        #endif
    }

    func sleepSamples(for date: Date) async -> [SleepStageSample] {
        #if HEALTHKIT_ENABLED
        let categoryType = HKCategoryType(.sleepAnalysis)
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return [] }
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)

        let samples: [HKCategorySample] = await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: categoryType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)]
            ) { _, result, _ in
                let items = (result as? [HKCategorySample]) ?? []
                continuation.resume(returning: items)
            }
            store.execute(query)
        }

        return samples.compactMap { sample in
            let stage: SleepStage
            switch sample.value {
            case .asleepREM: stage = .rem
            case .asleepCore: stage = .core
            case .asleepDeep: stage = .deep
            case .awake: stage = .awake
            default: return nil // inBed и прочие — не длительность сна
            }
            return SleepStageSample(
                stage: stage,
                start: sample.startDate,
                end: sample.endDate,
                source: sample.sourceRevision.source.name
            )
        }
        #else
        return []
        #endif
    }

    // MARK: - Вспомогательное (только при включённом HealthKit)

    #if HEALTHKIT_ENABLED
    private func quantitySum(_ identifier: HKQuantityTypeIdentifier, unit: HKUnit, date: Date) async -> Double {
        guard let type = HKQuantityType(identifier) else { return 0 }
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return 0 }
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: type,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, stats, _ in
                let sum = stats?.sumQuantity()?.doubleValue(for: unit) ?? 0
                continuation.resume(returning: sum)
            }
            store.execute(query)
        }
    }

    private func latestQuantity(_ identifier: HKQuantityTypeIdentifier, unit: HKUnit, date: Date?) async -> Double? {
        guard let type = HKQuantityType(identifier) else { return nil }
        let samples: [HKQuantitySample] = await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: type,
                predicate: nil,
                limit: 1,
                sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)]
            ) { _, result, _ in
                let items = (result as? [HKQuantitySample]) ?? []
                continuation.resume(returning: items)
            }
            store.execute(query)
        }
        guard let sample = samples.first else { return nil }
        if let limit = date, sample.startDate < limit { return nil }
        return sample.quantity.doubleValue(for: unit)
    }
    #endif
}
