import UIKit

class HeaderCell: UITableViewCell {
   
    @IBOutlet weak var searchBar: UISearchBar!     // connect your Search Bar
    @IBOutlet weak var reportsCard: UIView!
    @IBOutlet weak var thisMonthCard: UIView!
    @IBOutlet weak var downloadsCard: UIView!
    @IBOutlet weak var totalReportsValueLabel: UILabel!
    @IBOutlet weak var totalReportsTitleLabel: UILabel!

    @IBOutlet weak var thisMonthValueLabel: UILabel!
    @IBOutlet weak var thisMonthTitleLabel: UILabel!

    @IBOutlet weak var downloadsValueLabel: UILabel!
    @IBOutlet weak var downloadsTitleLabel: UILabel!

    override func awakeFromNib() {
           super.awakeFromNib()
           setupUI()
       }
       
       private func setupCard(view: UIView) {
           view.layer.cornerRadius = 12
           view.layer.masksToBounds = false
           
           view.backgroundColor = .systemBackground
           
           view.layer.shadowColor = UIColor.black.cgColor
           view.layer.shadowOffset = CGSize(width: 0, height: 1)
           view.layer.shadowOpacity = 0.15
           view.layer.shadowRadius = 3
       }

       private func setupUI() {
           backgroundColor = .systemBackground
           contentView.backgroundColor = .systemBackground
           
           searchBar.placeholder = "Search reports.."

           totalReportsTitleLabel.text = "Total Reports"
           thisMonthTitleLabel.text = "This Month"
           downloadsTitleLabel.text = "Downloads"
           
           setupCard(view: reportsCard)
           setupCard(view: thisMonthCard)
           setupCard(view: downloadsCard)

          
       }

       // MARK: - Configure Stats Values
       func configure(total: Int, month: Int, downloads: Int) {
           totalReportsValueLabel.text = "\(total)"
           thisMonthValueLabel.text = "\(month)"
           downloadsValueLabel.text = "\(downloads)"
       }

       // MARK: - Show/Hide Stats (used by searching mode)
       func setStatsHidden(_ hidden: Bool) {
           reportsCard.isHidden = hidden
           thisMonthCard.isHidden = hidden
           downloadsCard.isHidden = hidden
       }
   }
