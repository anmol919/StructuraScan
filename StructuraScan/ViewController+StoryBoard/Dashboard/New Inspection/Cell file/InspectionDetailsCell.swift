//
//  InspectionDetailsCell.swift
//  StructuraScan
//
//  Created by Sagar Midha on 26/11/25.
//

import UIKit


class InspectionDetailsCell: UITableViewCell {

    @IBOutlet weak var locationTextField: UITextField!

    @IBOutlet weak var surfaceButton: UIButton!
    @IBOutlet weak var structuralButton: UIButton!
    @IBOutlet weak var settlementButton: UIButton!
    @IBOutlet weak var thermalButton: UIButton!

    @IBOutlet weak var severitySlider: UISlider!
    @IBOutlet weak var lengthTextField: UITextField!
    @IBOutlet weak var widthTextField: UITextField!
    @IBOutlet weak var notesTextView: UITextView!
    private(set) var selectedSeverityLevel: SeverityLevel = .low
    private(set) var selectedCrackType: CrackType?

    override func awakeFromNib() {
        super.awakeFromNib()

        severitySlider.minimumValue = 0
        severitySlider.maximumValue = 3
        severitySlider.isContinuous = true

        locationTextField.autocapitalizationType = .words
        resetCrackButtons()
        setupTextFieldUI()
        styleMMHeaderLabels()
    }
    
    private func setupTextFieldUI() {
        let textInputs: [UIView] = [locationTextField, lengthTextField, widthTextField, notesTextView]
        
        for input in textInputs {
            input.layer.cornerRadius = 8
            input.layer.borderWidth = 0.5
            input.layer.borderColor = UIColor.systemGray4.cgColor
            input.backgroundColor = .systemGray6
            input.clipsToBounds = true
        }
    }

    private func styleMMHeaderLabels() {
        applyMMStyle(in: self)
    }

    private func applyMMStyle(in view: UIView) {
        for subview in view.subviews {
            if let lbl = subview as? UILabel, let text = lbl.text,
               (text == "Length (mm)" || text == "Width (mm)") {
                let mainPart = text.replacingOccurrences(of: " (mm)", with: "")
                let attr = NSMutableAttributedString(
                    string: mainPart,
                    attributes: [
                        .font: UIFont.boldSystemFont(ofSize: 16),
                        .foregroundColor: UIColor.label
                    ]
                )
                attr.append(NSAttributedString(
                    string: " (mm)",
                    attributes: [
                        .font: UIFont.systemFont(ofSize: 11),
                        .foregroundColor: UIColor.secondaryLabel
                    ]
                ))
                lbl.attributedText = attr
            }
            applyMMStyle(in: subview)
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        resetCrackButtons()
    }

    // MARK: - Crack Type
    @IBAction func crackTypeTapped(_ sender: UIButton) {

        let type: CrackType
        switch sender {
        case surfaceButton: type = .surface
        case structuralButton: type = .structural
        case settlementButton: type = .settlement
        default: type = .thermal
        }

        selectedCrackType = type
        updateCrackButtons(selected: type)
    }

    private func updateCrackButtons(selected: CrackType?) {
        let buttons: [(UIButton, CrackType)] = [
            (surfaceButton, .surface),
            (structuralButton, .structural),
            (settlementButton, .settlement),
            (thermalButton, .thermal)
        ]

        for (button, type) in buttons {
            let isSelected = selected == type
            button.backgroundColor = isSelected ? .systemOrange : .systemGray6
            button.setTitleColor(isSelected ? .white : .black, for: .normal)
            button.layer.cornerRadius = 8
            button.layer.masksToBounds = true
        }
    }

    private func resetCrackButtons() {
        updateCrackButtons(selected: nil)
        selectedCrackType = nil
    }

    func configure(autoLength: Double?, autoWidth: Double?) {
        // length and width come in as meters from ARScanResult.
        // The form fields are labelled "(mm)", so convert ×1000.
        if let length = autoLength, length > 0 {
            let lengthMM = length * 1000
            lengthTextField.text = lengthMM.truncatingRemainder(dividingBy: 1) == 0
                ? String(format: "%.0f", lengthMM)
                : String(format: "%.1f", lengthMM)
        }
        if let width = autoWidth, width > 0 {
            let widthMM = width * 1000
            widthTextField.text = widthMM.truncatingRemainder(dividingBy: 1) == 0
                ? String(format: "%.0f", widthMM)
                : String(format: "%.1f", widthMM)
        }
    }
    
    func configure(with inspection: Inspection?) {
        guard let inspection = inspection else { return }
        
        locationTextField.text = inspection.location
        lengthTextField.text = String(format: "%.1f", inspection.length)
        widthTextField.text = String(format: "%.1f", inspection.width)
        notesTextView.text = (inspection.notes?.isEmpty == false) ? inspection.notes : inspection.description
        
        selectedSeverityLevel = inspection.severity
        severitySlider.value = floatValue(from: inspection.severity)
        
        selectedCrackType = inspection.crackType
        updateCrackButtons(selected: inspection.crackType)
    }
    
    private func floatValue(from severity: SeverityLevel) -> Float {
        switch severity {
        case .low: return 0
        case .medium: return 1
        case .high: return 2
        case .critical: return 3
        }
    }
    
    
    @IBAction func selectorValueChanged(_ sender: UISlider) {
        sender.value = round(sender.value)
        selectedSeverityLevel = severity(from: sender.value)
    }
    

    private func severity(from value: Float) -> SeverityLevel {
        switch Int(value) {
        case 0: return .low
        case 1: return .medium
        case 2: return .high
        default: return .critical
        }
    }
}
