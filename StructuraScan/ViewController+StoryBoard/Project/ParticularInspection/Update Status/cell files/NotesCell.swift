//
//  NotesCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 15/12/25.
//

import UIKit

protocol NotesCellDelegate: AnyObject {
    func notesCell(_ cell: NotesCell, didChangeText text: String)
    func notesCellDidTapUpdate(_ cell: NotesCell)
}


class NotesCell: UITableViewCell, UITextViewDelegate {

    @IBOutlet weak var notesView: UIView!
    @IBOutlet weak var notesTextView: UITextView!
    @IBOutlet weak var placeholderLabel: UILabel!
    @IBOutlet weak var updateButton: UIButton!
    

    weak var delegate: NotesCellDelegate?

    override func awakeFromNib() {
        super.awakeFromNib()

        notesTextView.delegate = self
        notesView.layer.cornerRadius = 8
        notesView.layer.shadowColor = UIColor.black.cgColor
        notesView.layer.shadowOpacity = 0.2
        notesView.layer.shadowOffset = CGSize(width: 0, height: 2)
        notesView.layer.shadowRadius = 4
        
        placeholderLabel.isHidden = !notesTextView.text.isEmpty
        
    }

    // MARK: - TextView Delegate

    func textViewDidChange(_ textView: UITextView) {
        
        placeholderLabel.isHidden = !textView.text.isEmpty
        
        delegate?.notesCell(self, didChangeText: textView.text)
    }
    

    
    @IBAction func updateButtonTapped(_ sender: UIButton) {
           delegate?.notesCellDidTapUpdate(self)
       }

    override func prepareForReuse() {
        super.prepareForReuse()
        notesTextView.text = ""
    }
}
