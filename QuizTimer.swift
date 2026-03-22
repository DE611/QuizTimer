import AppKit

// MARK: - Circular Progress View

class CircularProgressView: NSView {
    var progress: CGFloat = 1.0 {
        didSet { needsDisplay = true }
    }
    var progressColor: NSColor = .systemGreen
    var isOvertime: Bool = false {
        didSet { needsDisplay = true }
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let radius = min(bounds.width, bounds.height) / 2 - 8
        let startAngle: CGFloat = 90

        let bgPath = NSBezierPath()
        bgPath.appendArc(withCenter: center, radius: radius, startAngle: 0, endAngle: 360)
        if isOvertime {
            NSColor(red: 0.4, green: 0.1, blue: 0.1, alpha: 1.0).setStroke()
        } else {
            NSColor(white: 0.3, alpha: 1.0).setStroke()
        }
        bgPath.lineWidth = 6
        bgPath.stroke()

        if isOvertime {
            let overtimePath = NSBezierPath()
            overtimePath.appendArc(withCenter: center, radius: radius, startAngle: 0, endAngle: 360)
            NSColor.systemRed.withAlphaComponent(0.6).setStroke()
            overtimePath.lineWidth = 6
            overtimePath.stroke()
        } else if progress > 0 {
            let endAngle: CGFloat = startAngle - (360 * progress)
            let progressPath = NSBezierPath()
            progressPath.appendArc(withCenter: center, radius: radius,
                                   startAngle: startAngle, endAngle: endAngle, clockwise: true)
            progressColor.setStroke()
            progressPath.lineWidth = 6
            progressPath.lineCapStyle = .round
            progressPath.stroke()
        }
    }
}

// MARK: - App Controller

class TimerAppController: NSObject, NSApplicationDelegate, NSWindowDelegate {
    // Windows
    var setupWindow: NSWindow!
    var timerWindow: NSWindow!
    var resultWindow: NSWindow!

    // Setup UI
    var questionsField: NSTextField!
    var timeField: NSTextField!
    var startButton: NSButton!

    // Timer UI
    var questionLabel: NSTextField!
    var timerLabel: NSTextField!
    var hintLabel: NSTextField!
    var statusLabel: NSTextField!
    var circularProgress: CircularProgressView!
    var nextButton: NSButton!

    // State
    var currentQuestion = 1
    var remainingSeconds = 90
    var overtimeSeconds = 0
    var isOvertime = false
    var timer: Timer?
    var totalQuestions = 50
    var totalTime = 90

    // Results: question number -> overtime seconds (only tracked if overtime > 0)
    var overtimeRecords: [(question: Int, seconds: Int)] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        showSetupWindow()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
        timer = nil
    }

    // Any window's X button → kill everything
    func windowWillClose(_ notification: Notification) {
        timer?.invalidate()
        timer = nil
        NSApp.terminate(nil)
    }

    // MARK: - Setup Window

    func showSetupWindow() {
        let width: CGFloat = 300
        let height: CGFloat = 280

        let screenFrame = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 800, height: 600)
        let originX = screenFrame.midX - width / 2
        let originY = screenFrame.midY - height / 2
        let windowRect = NSRect(x: originX, y: originY, width: width, height: height)

        setupWindow = NSWindow(
            contentRect: windowRect,
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        setupWindow.backgroundColor = NSColor(white: 0.12, alpha: 0.95)
        setupWindow.title = "Quiz Timer"
        setupWindow.isMovableByWindowBackground = true
        setupWindow.titlebarAppearsTransparent = true
        setupWindow.titleVisibility = .hidden

        let contentView = setupWindow.contentView!
        var y: CGFloat = height - 30

        let titleLabel = makeLabel(fontSize: 20, bold: true)
        titleLabel.stringValue = "⏱ 문제 풀이 타이머"
        titleLabel.textColor = .white
        titleLabel.frame = NSRect(x: 0, y: y - 20, width: width, height: 30)
        contentView.addSubview(titleLabel)
        y -= 60

        let qLabel = makeLabel(fontSize: 14, bold: false)
        qLabel.stringValue = "총 문항 수"
        qLabel.textColor = NSColor(white: 0.7, alpha: 1.0)
        qLabel.alignment = .left
        qLabel.frame = NSRect(x: 30, y: y, width: 120, height: 22)
        contentView.addSubview(qLabel)

        questionsField = NSTextField(frame: NSRect(x: 160, y: y, width: 100, height: 26))
        questionsField.stringValue = "50"
        questionsField.alignment = .center
        questionsField.font = NSFont.monospacedDigitSystemFont(ofSize: 16, weight: .medium)
        questionsField.bezelStyle = .roundedBezel
        questionsField.focusRingType = .none
        contentView.addSubview(questionsField)
        y -= 50

        let tLabel = makeLabel(fontSize: 14, bold: false)
        tLabel.stringValue = "문항 당 시간 (초)"
        tLabel.textColor = NSColor(white: 0.7, alpha: 1.0)
        tLabel.alignment = .left
        tLabel.frame = NSRect(x: 30, y: y, width: 130, height: 22)
        contentView.addSubview(tLabel)

        timeField = NSTextField(frame: NSRect(x: 160, y: y, width: 100, height: 26))
        timeField.stringValue = "90"
        timeField.alignment = .center
        timeField.font = NSFont.monospacedDigitSystemFont(ofSize: 16, weight: .medium)
        timeField.bezelStyle = .roundedBezel
        timeField.focusRingType = .none
        contentView.addSubview(timeField)
        y -= 60

        startButton = NSButton(frame: NSRect(x: 50, y: y, width: 200, height: 44))
        startButton.title = "▶  시작하기"
        startButton.bezelStyle = .rounded
        startButton.font = NSFont.systemFont(ofSize: 16, weight: .semibold)
        startButton.contentTintColor = .white
        startButton.target = self
        startButton.action = #selector(startClicked)
        contentView.addSubview(startButton)

        setupWindow.delegate = self
        setupWindow.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func startClicked() {
        let q = Int(questionsField.stringValue) ?? 50
        let t = Int(timeField.stringValue) ?? 90

        if q < 1 || q > 999 {
            showAlert("문항 수는 1~999 사이로 입력해주세요.")
            return
        }
        if t < 5 || t > 9999 {
            showAlert("시간은 5~9999초 사이로 입력해주세요.")
            return
        }

        totalQuestions = q
        totalTime = t
        currentQuestion = 1
        overtimeRecords = []

        // Remove delegate before closing so it doesn't trigger terminate
        setupWindow.delegate = nil
        setupWindow.close()
        showTimerWindow()
        startQuestion()
    }

    func showAlert(_ message: String) {
        let alert = NSAlert()
        alert.messageText = "입력 오류"
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.addButton(withTitle: "확인")
        alert.beginSheetModal(for: setupWindow, completionHandler: nil)
    }

    // MARK: - Timer Window

    func showTimerWindow() {
        let width: CGFloat = 200
        let height: CGFloat = 280

        let screenFrame = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 800, height: 600)
        let originX = screenFrame.maxX - width - 20
        let originY = screenFrame.maxY - height - 20
        let windowRect = NSRect(x: originX, y: originY, width: width, height: height)

        timerWindow = NSWindow(
            contentRect: windowRect,
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        timerWindow.level = .floating
        timerWindow.isOpaque = false
        timerWindow.backgroundColor = NSColor(white: 0.12, alpha: 0.95)
        timerWindow.title = "Quiz Timer"
        timerWindow.isMovableByWindowBackground = true
        timerWindow.titlebarAppearsTransparent = true
        timerWindow.titleVisibility = .hidden

        let contentView = timerWindow.contentView!

        questionLabel = makeLabel(fontSize: 16, bold: true)
        questionLabel.textColor = .white
        questionLabel.frame = NSRect(x: 0, y: height - 40, width: width, height: 30)
        contentView.addSubview(questionLabel)

        circularProgress = CircularProgressView(frame: NSRect(x: 30, y: 95, width: 140, height: 140))
        contentView.addSubview(circularProgress)

        timerLabel = makeLabel(fontSize: 38, bold: true)
        timerLabel.textColor = .systemGreen
        timerLabel.frame = NSRect(x: 30, y: 135, width: 140, height: 50)
        contentView.addSubview(timerLabel)

        hintLabel = makeLabel(fontSize: 13, bold: false)
        hintLabel.textColor = NSColor(white: 0.6, alpha: 1.0)
        hintLabel.stringValue = "초 남음"
        hintLabel.frame = NSRect(x: 30, y: 118, width: 140, height: 20)
        contentView.addSubview(hintLabel)

        statusLabel = makeLabel(fontSize: 13, bold: false)
        statusLabel.textColor = NSColor(white: 0.5, alpha: 1.0)
        statusLabel.frame = NSRect(x: 0, y: 58, width: width, height: 25)
        contentView.addSubview(statusLabel)

        nextButton = NSButton(frame: NSRect(x: 25, y: 12, width: 150, height: 36))
        nextButton.title = "다음 문항 ▶"
        nextButton.bezelStyle = .rounded
        nextButton.font = NSFont.systemFont(ofSize: 14, weight: .semibold)
        nextButton.contentTintColor = .white
        nextButton.target = self
        nextButton.action = #selector(nextClicked)
        contentView.addSubview(nextButton)

        timerWindow.delegate = self
        timerWindow.orderFrontRegardless()
    }

    @objc func nextClicked() {
        timer?.invalidate()
        recordCurrentOvertime()

        if currentQuestion < totalQuestions {
            currentQuestion += 1
            startQuestion()
        } else {
            finishAll()
        }
    }

    func recordCurrentOvertime() {
        if isOvertime && overtimeSeconds > 0 {
            overtimeRecords.append((question: currentQuestion, seconds: overtimeSeconds))
        }
    }

    // MARK: - Timer Logic

    func startQuestion() {
        remainingSeconds = totalTime
        overtimeSeconds = 0
        isOvertime = false
        circularProgress.isOvertime = false

        questionLabel.stringValue = "📝 \(currentQuestion)번 문항 / \(totalQuestions)"
        statusLabel.stringValue = "문제 풀이 중..."
        statusLabel.textColor = NSColor(white: 0.5, alpha: 1.0)
        hintLabel.stringValue = "초 남음"
        hintLabel.textColor = NSColor(white: 0.6, alpha: 1.0)

        if currentQuestion < totalQuestions {
            nextButton.title = "다음 문항 ▶"
        } else {
            nextButton.title = "완료 ✓"
        }

        updateDisplay()

        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    func tick() {
        if !isOvertime {
            remainingSeconds -= 1
            updateDisplay()

            if remainingSeconds == 5 {
                statusLabel.stringValue = "⚠️ 5초 남음!"
                statusLabel.textColor = .systemRed
                NSApp.requestUserAttention(.criticalRequest)
            }

            if remainingSeconds <= 0 {
                isOvertime = true
                circularProgress.isOvertime = true
                overtimeSeconds = 0
                statusLabel.stringValue = "⏰ 시간 초과!"
                statusLabel.textColor = .systemRed
                hintLabel.stringValue = "초 초과"
                hintLabel.textColor = .systemRed
                NSApp.requestUserAttention(.criticalRequest)
                updateOvertimeDisplay()
            }
        } else {
            overtimeSeconds += 1
            updateOvertimeDisplay()
        }
    }

    func updateDisplay() {
        if totalTime >= 120 {
            let mins = remainingSeconds / 60
            let secs = remainingSeconds % 60
            timerLabel.stringValue = String(format: "%d:%02d", mins, secs)
        } else {
            timerLabel.stringValue = "\(remainingSeconds)"
        }

        let progress = CGFloat(remainingSeconds) / CGFloat(totalTime)
        circularProgress.progress = progress

        let ratio = Double(remainingSeconds) / Double(totalTime)
        let color: NSColor
        if ratio > 0.33 {
            color = .systemGreen
        } else if ratio > 0.11 {
            color = .systemYellow
        } else {
            color = .systemRed
        }
        timerLabel.textColor = color
        circularProgress.progressColor = color
        circularProgress.needsDisplay = true
    }

    func updateOvertimeDisplay() {
        timerLabel.stringValue = "+\(overtimeSeconds)"
        timerLabel.textColor = .systemRed
        circularProgress.progress = 0
        circularProgress.needsDisplay = true
    }

    // MARK: - Finish & Results

    func finishAll() {
        timer?.invalidate()
        timer = nil
        // Remove delegate before closing so it doesn't trigger terminate
        timerWindow.delegate = nil
        timerWindow.close()
        showResultWindow()
    }

    func showResultWindow() {
        let width: CGFloat = 360
        let rowHeight: CGFloat = 28
        let headerHeight: CGFloat = 90
        let footerHeight: CGFloat = 70

        let hasOvertime = !overtimeRecords.isEmpty
        let listHeight: CGFloat = hasOvertime
            ? CGFloat(overtimeRecords.count) * rowHeight + 40
            : 50
        let totalHeight = headerHeight + listHeight + footerHeight
        let maxHeight: CGFloat = 500
        let windowHeight = min(totalHeight, maxHeight)

        let screenFrame = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 800, height: 600)
        let originX = screenFrame.midX - width / 2
        let originY = screenFrame.midY - windowHeight / 2
        let windowRect = NSRect(x: originX, y: originY, width: width, height: windowHeight)

        resultWindow = NSWindow(
            contentRect: windowRect,
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        resultWindow.backgroundColor = NSColor(white: 0.12, alpha: 0.95)
        resultWindow.title = "결과"
        resultWindow.isMovableByWindowBackground = true
        resultWindow.titlebarAppearsTransparent = true
        resultWindow.titleVisibility = .hidden

        // Use a scroll view for the content
        let scrollView = NSScrollView(frame: NSRect(x: 0, y: footerHeight, width: width, height: windowHeight - footerHeight))
        scrollView.hasVerticalScroller = true
        scrollView.drawsBackground = false
        scrollView.autohidesScrollers = true

        let docHeight = headerHeight + listHeight
        let docView = NSView(frame: NSRect(x: 0, y: 0, width: width, height: docHeight))

        var y = docHeight

        // Title
        y -= 40
        let titleLabel = makeLabel(fontSize: 20, bold: true)
        titleLabel.stringValue = "🎉 수고하셨습니다!"
        titleLabel.textColor = .white
        titleLabel.frame = NSRect(x: 0, y: y, width: width, height: 30)
        docView.addSubview(titleLabel)

        // Summary
        y -= 30
        let summaryLabel = makeLabel(fontSize: 14, bold: false)
        summaryLabel.textColor = NSColor(white: 0.6, alpha: 1.0)
        summaryLabel.stringValue = "총 \(totalQuestions)문항 완료  |  제한시간 \(totalTime)초/문항"
        summaryLabel.frame = NSRect(x: 0, y: y, width: width, height: 22)
        docView.addSubview(summaryLabel)

        y -= 30

        if hasOvertime {
            // Section header
            let sectionLabel = makeLabel(fontSize: 14, bold: true)
            sectionLabel.stringValue = "⏰ 시간 초과 문항 (\(overtimeRecords.count)개)"
            sectionLabel.textColor = .systemOrange
            sectionLabel.frame = NSRect(x: 20, y: y, width: width - 40, height: 22)
            sectionLabel.alignment = .left
            docView.addSubview(sectionLabel)
            y -= 8

            // Divider
            let divider = NSView(frame: NSRect(x: 20, y: y, width: width - 40, height: 1))
            divider.wantsLayer = true
            divider.layer?.backgroundColor = NSColor(white: 0.3, alpha: 1.0).cgColor
            docView.addSubview(divider)
            y -= 6

            // Each overtime record
            for record in overtimeRecords {
                y -= rowHeight

                let numLabel = makeLabel(fontSize: 14, bold: true)
                numLabel.stringValue = "\(record.question)번"
                numLabel.textColor = .white
                numLabel.alignment = .left
                numLabel.frame = NSRect(x: 30, y: y, width: 80, height: 22)
                docView.addSubview(numLabel)

                let bar = NSView(frame: NSRect(x: 100, y: y + 4, width: min(CGFloat(record.seconds) * 2.5, 160), height: 14))
                bar.wantsLayer = true
                bar.layer?.backgroundColor = NSColor.systemRed.withAlphaComponent(0.5).cgColor
                bar.layer?.cornerRadius = 3
                docView.addSubview(bar)

                let secLabel = makeLabel(fontSize: 14, bold: true)
                secLabel.stringValue = "+\(record.seconds)초"
                secLabel.textColor = .systemRed
                secLabel.alignment = .right
                secLabel.frame = NSRect(x: width - 100, y: y, width: 70, height: 22)
                docView.addSubview(secLabel)
            }

            // Total overtime
            y -= 10
            let totalDivider = NSView(frame: NSRect(x: 20, y: y, width: width - 40, height: 1))
            totalDivider.wantsLayer = true
            totalDivider.layer?.backgroundColor = NSColor(white: 0.3, alpha: 1.0).cgColor
            docView.addSubview(totalDivider)

        } else {
            // No overtime - congratulations
            y -= 30
            let perfectLabel = makeLabel(fontSize: 16, bold: true)
            perfectLabel.stringValue = "✅ 모든 문항을 시간 내에 풀었습니다!"
            perfectLabel.textColor = .systemGreen
            perfectLabel.frame = NSRect(x: 0, y: y, width: width, height: 24)
            docView.addSubview(perfectLabel)
        }

        scrollView.documentView = docView
        resultWindow.contentView!.addSubview(scrollView)

        // Footer: close button
        let closeButton = NSButton(frame: NSRect(x: width / 2 - 75, y: 18, width: 150, height: 36))
        closeButton.title = "닫기"
        closeButton.bezelStyle = .rounded
        closeButton.font = NSFont.systemFont(ofSize: 14, weight: .semibold)
        closeButton.contentTintColor = .white
        closeButton.target = self
        closeButton.action = #selector(closeResult)
        resultWindow.contentView!.addSubview(closeButton)

        resultWindow.delegate = self
        resultWindow.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func closeResult() {
        resultWindow.close()
        NSApp.terminate(nil)
    }

    // MARK: - Helpers

    func makeLabel(fontSize: CGFloat, bold: Bool) -> NSTextField {
        let label = NSTextField(frame: .zero)
        label.isEditable = false
        label.isBordered = false
        label.drawsBackground = false
        label.alignment = .center
        label.font = bold
            ? NSFont.monospacedDigitSystemFont(ofSize: fontSize, weight: .bold)
            : NSFont.monospacedDigitSystemFont(ofSize: fontSize, weight: .regular)
        return label
    }
}

// MARK: - Main

let app = NSApplication.shared
let delegate = TimerAppController()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
