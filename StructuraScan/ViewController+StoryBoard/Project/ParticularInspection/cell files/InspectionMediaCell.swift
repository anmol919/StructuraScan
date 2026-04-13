//
//  InspectionMediaCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 08/12/25.
//


import UIKit

class InspectionMediaCell: UITableViewCell {
    
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var iconImageView: UIView!
    @IBOutlet weak var collectionView: UICollectionView!
    @IBOutlet weak var emptyLabel: UILabel!
    
    private var imageUrls: [String] = []
    
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
        setupCollectionView()
        emptyLabel.isHidden = true
    }
    
    private func setupUI() {
        containerView.layer.cornerRadius = 16
        containerView.layer.shadowColor = UIColor.black.cgColor
        containerView.layer.shadowOpacity = 0.08
        containerView.layer.shadowRadius = 4
        containerView.layer.shadowOffset = CGSize(width: 0, height: 2)
        containerView.layer.masksToBounds = false
        
        iconImageView.layer.cornerRadius = 15
    }
    
    private func setupCollectionView() {
        collectionView.collectionViewLayout = createMediaLayout()
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.dataSource = self
        collectionView.delegate = self
    }
    
    
    /// Configure cell with inspection images
    func configure(with inspection: Inspection) {
        self.imageUrls = inspection.imageUrls ?? []
        
        emptyLabel.isHidden = !imageUrls.isEmpty
        collectionView.isHidden = imageUrls.isEmpty
        
        /// Reload layout based on image count
        collectionView.setCollectionViewLayout(createMediaLayout(), animated: false)
        collectionView.reloadData()
    }
    
    
    
    // MARK: FIXED — now inside the class
    private func createMediaLayout() -> UICollectionViewLayout {
        
        return UICollectionViewCompositionalLayout { section, env in
            
            // ---------------------------
            // CASE 1 → 1 IMAGE
            // ---------------------------
            
            if self.imageUrls.count == 1 {
                
                let itemSize = NSCollectionLayoutSize(
                    widthDimension: .fractionalWidth(1.0),
                    heightDimension: .absolute(220)
                )
                let item = NSCollectionLayoutItem(layoutSize: itemSize)
                
                let groupSize = NSCollectionLayoutSize(
                    widthDimension: .fractionalWidth(1.0),
                    heightDimension: .absolute(220)
                )
                let group = NSCollectionLayoutGroup.horizontal(
                    layoutSize: groupSize,
                    subitems: [item]
                )
                
                let section = NSCollectionLayoutSection(group: group)
                section.contentInsets = NSDirectionalEdgeInsets(
                    top: 10, leading: 16, bottom: 10, trailing: 16
                )
                return section
            }
            
            // ---------------------------
            // CASE 2 → MULTIPLE IMAGES
            // ---------------------------
            
            let itemSize = NSCollectionLayoutSize(
                widthDimension: .absolute(140),
                heightDimension: .absolute(140)
            )
            let item = NSCollectionLayoutItem(layoutSize: itemSize)
            
            item.contentInsets = NSDirectionalEdgeInsets(
                top: 5, leading: 5, bottom: 5, trailing: 5
            )
            
            let groupSize = NSCollectionLayoutSize(
                widthDimension: .estimated(150),
                heightDimension: .absolute(150)
            )
            let group = NSCollectionLayoutGroup.horizontal(
                layoutSize: groupSize,
                subitems: [item]
            )
            
            let section = NSCollectionLayoutSection(group: group)
            section.orthogonalScrollingBehavior = .continuous
            section.contentInsets = NSDirectionalEdgeInsets(
                top: 10, leading: 16, bottom: 10, trailing: 16
            )
            
            return section
        }
    }
}


// MARK: - Collection View DataSource & Delegate
extension InspectionMediaCell: UICollectionViewDataSource, UICollectionViewDelegate {
    
    func collectionView(_ collectionView: UICollectionView,
                        numberOfItemsInSection section: Int) -> Int {
        return imageUrls.count
    }
    
    func collectionView(_ collectionView: UICollectionView,
                        cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        
        let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: "MediaImageCell",
            for: indexPath
        ) as! MediaImageCell
        
        cell.imageView.loadImage(from: imageUrls[indexPath.item], placeholder: UIImage(systemName: "photo.artframe"))
        return cell
    }
    
    /// Fullscreen preview
    func collectionView(_ collectionView: UICollectionView,
                        didSelectItemAt indexPath: IndexPath) {
        
        guard let parent = self.parentViewController else { return }
        
        let fullVC = FullScreenImageViewController()
        fullVC.modalPresentationStyle = .fullScreen
        // Pass image if loaded, or pass URL to fullVC if it supports it
        fullVC.image = (collectionView.cellForItem(at: indexPath) as? MediaImageCell)?.imageView.image
        
        parent.present(fullVC, animated: true)
    }
}
