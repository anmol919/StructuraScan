//
//  HomeStatsTableViewCell.swift
//  StructuraScan
//
//  Created by AARYUSHI on 25/11/25.
//

import UIKit

 class HomeStatsTableViewCell: UITableViewCell {

    // MARK: - Card 1 IBOutlets (Active Projects)
    @IBOutlet weak var card1Container: UIView!
    @IBOutlet weak var card1CountLabel: UILabel!
    
    // MARK: - Card 2 IBOutlets (Defects)
    @IBOutlet weak var card2Container: UIView!
    @IBOutlet weak var card2CountLabel: UILabel!
    

    // MARK: - Card 3 IBOutlets (Critical Issues)
    @IBOutlet weak var card3Container: UIView!
    @IBOutlet weak var card3CountLabel: UILabel!
   
     // MARK: - Lifecycle
       override func awakeFromNib() {
           super.awakeFromNib()
        
           //setupStaticStyling()
           
//           // temporary placeholder until controller sets values
//           card1CountLabel.text = "-"
//           card2CountLabel.text = "-"
//           card3CountLabel.text = "-"
       }
       
       override func layoutSubviews() {
           super.layoutSubviews()
           
           // Card styling
           [card1Container, card2Container, card3Container].forEach {
               applyCardStyle($0)
           }
       }
       
//       override func prepareForReuse() {
//           super.prepareForReuse()
//           card1CountLabel.text = "-"
//           card2CountLabel.text = "-"
//           card3CountLabel.text = "-"
//       }
       
       
       // MARK: - PUBLIC CONFIGURE (Controller passes values here)
       func configure(activeProjects: Int,
                      totalDefects: Int,
                      criticalIssues: Int) {
           card1CountLabel.text = "\(activeProjects)"
           card2CountLabel.text = "\(totalDefects)"
           card3CountLabel.text = "\(criticalIssues)"
       }
       
       
       private func applyCardStyle(_ view: UIView?) {
           guard let v = view else { return }
           v.backgroundColor = .systemBackground
           v.layer.cornerRadius = 12
           v.layer.shadowColor = UIColor.black.cgColor
           v.layer.shadowOffset = CGSize(width: 0, height: 1)
           v.layer.shadowRadius = 3
           v.layer.shadowOpacity = 0.1
           v.layer.masksToBounds = false
       }
        
       func showCustomSkeleton() {
           card1Container.showSkeleton()
           card2Container.showSkeleton()
           card3Container.showSkeleton()
       }

       func hideCustomSkeleton() {
           card1Container.hideSkeleton()
           card2Container.hideSkeleton()
           card3Container.hideSkeleton()
       }
   }
