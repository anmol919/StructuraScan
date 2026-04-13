//
//  DateRangeTableViewCell.swift
//  StructuraScan
//
//  Created by Sagar Midha on 18/12/25.
//

import UIKit

class DateRangeTableViewCell: UITableViewCell {

    @IBOutlet weak var dateRangeButton: UIButton!
    @IBOutlet weak var container: UIView!
    private var ranges: [DateRange] = []
       private var selectedRange: DateRange?

       var onSelect: ((DateRange) -> Void)?

       override func awakeFromNib() {
           super.awakeFromNib()

           dateRangeButton.layer.cornerRadius = 10
           dateRangeButton.layer.masksToBounds = true

           container.layer.cornerRadius = 10
           container.layer.borderWidth = 0.4

           dateRangeButton.showsMenuAsPrimaryAction = true
       }

       // MARK: - Configure
       func configure(with ranges: [DateRange], selected: DateRange?) {
           self.ranges = ranges
           self.selectedRange = selected

           if let selected = selected {
               dateRangeButton.setTitle(format(range: selected), for: .normal)
           } else {
               dateRangeButton.setTitle("Select Period", for: .normal)
           }

           dateRangeButton.menu = makeMenu()
       }

       // MARK: - Menu
       private func makeMenu() -> UIMenu {
           let actions = ranges.map { range in
               return UIAction(title: format(range: range)) { [weak self] _ in
                   guard let self else { return }

                   self.selectedRange = range
                   self.dateRangeButton.setTitle(self.format(range: range), for: .normal)
                   self.onSelect?(range)
               }
           }

           return UIMenu(title: "Select Report Period", children: actions)
       }

       // MARK: - Formatter
       private func format(range: DateRange) -> String {
           let formatter = DateFormatter()
           formatter.dateStyle = .medium
           return "\(formatter.string(from: range.startDate)) – \(formatter.string(from: range.endDate))"
       }
   }
