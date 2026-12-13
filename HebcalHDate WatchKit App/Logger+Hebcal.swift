//
//  Logger+Hebcal.swift
//  HebcalHDate WatchKit App
//

import os

extension Logger {
    private static let subsystem = "com.hebcal.HebcalHDate.watchkitapp"
    static let model = Logger(subsystem: subsystem, category: "Model")
    static let app = Logger(subsystem: subsystem, category: "App")
}
