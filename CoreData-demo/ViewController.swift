import UIKit
import CoreData

final class ViewController: UIViewController {
    private let persistenceController = PersistenceController.shared
    private var fetchedResultsController: NSFetchedResultsController<TodoItem>!

    private let headerLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.font = .systemFont(ofSize: 15, weight: .medium)
        label.textColor = .secondaryLabel
        label.text = "Core Data interview demo: `NSPersistentContainer`, `NSManagedObjectContext`, `NSFetchRequest`, `NSFetchedResultsController`, `objectID`."
        return label
    }()

    private let titleField: UITextField = {
        let field = UITextField()
        field.borderStyle = .roundedRect
        field.placeholder = "New todo title"
        field.autocorrectionType = .no
        return field
    }()

    private let addButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Add", for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        return button
    }()

    private let filterControl: UISegmentedControl = {
        let control = UISegmentedControl(items: ["All", "Favorites"])
        control.selectedSegmentIndex = 0
        return control
    }()

    private let tableView = UITableView(frame: .zero, style: .insetGrouped)

    private let footerLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.font = .systemFont(ofSize: 13)
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        return label
    }()

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Core Data Demo"
        view.backgroundColor = .systemBackground
        configureUI()
        configureFetchController()
        seedIfNeeded()
        configurePredicate()
        performFetch()
        updateFooter(with: nil)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        titleField.becomeFirstResponder()
    }

    private func configureUI() {
        let stack = UIStackView(arrangedSubviews: [headerLabel, titleField, addButton, filterControl, tableView, footerLabel])
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),

            addButton.heightAnchor.constraint(equalToConstant: 44),
            tableView.heightAnchor.constraint(greaterThanOrEqualToConstant: 250)
        ])

        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(TodoCell.self, forCellReuseIdentifier: TodoCell.reuseIdentifier)

        addButton.addTarget(self, action: #selector(addTapped), for: .touchUpInside)
        filterControl.addTarget(self, action: #selector(filterChanged), for: .valueChanged)
    }

    private func configureFetchController() {
        let request: NSFetchRequest<TodoItem> = TodoItem.fetchRequest()
        request.sortDescriptors = [
            NSSortDescriptor(key: #keyPath(TodoItem.isFavorite), ascending: false),
            NSSortDescriptor(key: #keyPath(TodoItem.createdAt), ascending: false)
        ]

        fetchedResultsController = NSFetchedResultsController(
            fetchRequest: request,
            managedObjectContext: persistenceController.viewContext,
            sectionNameKeyPath: nil,
            cacheName: nil
        )
        fetchedResultsController.delegate = self
    }

    private func performFetch() {
        do {
            try fetchedResultsController.performFetch()
            tableView.reloadData()
        } catch {
            print("Fetch failed: \(error)")
        }
    }

    private func seedIfNeeded() {
        let countRequest: NSFetchRequest<TodoItem> = TodoItem.fetchRequest()
        countRequest.fetchLimit = 1

        do {
            let count = try persistenceController.viewContext.count(for: countRequest)
            guard count == 0 else { return }

            ["Create a task", "Fetch with a predicate", "Delete from the context"].forEach { title in
                let item = TodoItem(context: persistenceController.viewContext)
                item.id = UUID().uuidString
                item.title = title
                item.createdAt = Date()
                item.isFavorite = title.contains("predicate")
            }

            persistenceController.saveContext()
        } catch {
            print("Seed check failed: \(error)")
        }
    }

    @objc private func addTapped() {
        guard let rawTitle = titleField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              !rawTitle.isEmpty else { return }

        let item = TodoItem(context: persistenceController.viewContext)
        item.id = UUID().uuidString
        item.title = rawTitle
        item.createdAt = Date()
        item.isFavorite = false

        persistenceController.saveContext()
        titleField.text = ""
        titleField.resignFirstResponder()
    }

    @objc private func filterChanged() {
        configurePredicate()
        performFetch()
    }

    private func configurePredicate() {
        switch filterControl.selectedSegmentIndex {
        case 1:
            fetchedResultsController.fetchRequest.predicate = NSPredicate(format: "%K == YES", #keyPath(TodoItem.isFavorite))
        default:
            fetchedResultsController.fetchRequest.predicate = nil
        }
    }

    private func updateFooter(with selectedItem: TodoItem?) {
        guard let selectedItem else {
            footerLabel.text = "Tap a row to see the difference between the custom `id` and Core Data’s `objectID`."
            return
        }

        footerLabel.text = """
        custom id: \(selectedItem.id ?? "")
        objectID: \(selectedItem.objectID.uriRepresentation().absoluteString)
        """
    }

    private func toggleFavorite(for item: TodoItem) {
        item.isFavorite.toggle()
        persistenceController.saveContext()
    }
}

extension ViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        fetchedResultsController.fetchedObjects?.count ?? 0
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: TodoCell.reuseIdentifier, for: indexPath) as! TodoCell
        let item = fetchedResultsController.object(at: indexPath)
        cell.configure(with: item)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let item = fetchedResultsController.object(at: indexPath)
        updateFooter(with: item)
        tableView.deselectRow(at: indexPath, animated: true)
    }

    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let item = fetchedResultsController.object(at: indexPath)

        let favorite = UIContextualAction(style: .normal, title: item.isFavorite ? "Unfavorite" : "Favorite") { [weak self] _, _, completion in
            self?.toggleFavorite(for: item)
            completion(true)
        }
        favorite.backgroundColor = .systemIndigo

        let delete = UIContextualAction(style: .destructive, title: "Delete") { [weak self] _, _, completion in
            self?.persistenceController.viewContext.delete(item)
            self?.persistenceController.saveContext()
            completion(true)
        }

        return UISwipeActionsConfiguration(actions: [delete, favorite])
    }
}

extension ViewController: NSFetchedResultsControllerDelegate {
    func controllerWillChangeContent(_ controller: NSFetchedResultsController<any NSFetchRequestResult>) {
        tableView.beginUpdates()
    }

    func controllerDidChangeContent(_ controller: NSFetchedResultsController<any NSFetchRequestResult>) {
        tableView.endUpdates()
    }

    func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, didChange anObject: Any, at indexPath: IndexPath?, for type: NSFetchedResultsChangeType, newIndexPath: IndexPath?) {
        switch type {
        case .insert:
            if let newIndexPath {
                tableView.insertRows(at: [newIndexPath], with: .automatic)
            }
        case .delete:
            if let indexPath {
                tableView.deleteRows(at: [indexPath], with: .automatic)
            }
        case .update:
            if let indexPath {
                tableView.reloadRows(at: [indexPath], with: .automatic)
            }
        case .move:
            if let indexPath, let newIndexPath {
                tableView.moveRow(at: indexPath, to: newIndexPath)
            }
        @unknown default:
            break
        }
    }
}

private final class TodoCell: UITableViewCell {
    static let reuseIdentifier = "TodoCell"

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: .subtitle, reuseIdentifier: reuseIdentifier)
        accessoryType = .disclosureIndicator
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with item: TodoItem) {
        textLabel?.text = item.title ?? "Untitled"
        let createdAt = item.createdAt ?? Date()
        detailTextLabel?.text = "\(createdAt.formatted(date: .abbreviated, time: .shortened)) • favorite: \(item.isFavorite ? "yes" : "no")"
        accessoryType = item.isFavorite ? .checkmark : .disclosureIndicator
    }
}
