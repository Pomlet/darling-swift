// NSCollectionViewDiffableDataSource: a collection view data source whose sections and items come from the last
// NSDiffableDataSourceSnapshot applied to it.
//
// Provenance. Declarations: Apple's public documentation
// (https://developer.apple.com/documentation/appkit/nscollectionviewdiffabledatasource-swift.class and its member
// pages): an open generic class over `<SectionIdentifierType: Hashable, ItemIdentifierType: Hashable>`, subclassable,
// with `ItemProvider`, `SupplementaryViewProvider`, `apply(_:animatingDifferences:completion:)` defaulting to animated
// with no completion, and the identifier and index lookups. Written for Darling; no Apple code.
// Behaviour: apply replaces the snapshot, reloads the collection view and then calls the completion on the calling
// thread. Differences are not animated.

@_exported import Foundation

/// A collection view data source driven by snapshots of section and item identifiers.
open class NSCollectionViewDiffableDataSource<SectionIdentifierType: Hashable, ItemIdentifierType: Hashable>:
    NSObject, NSCollectionViewDataSource {
    public typealias ItemProvider = (NSCollectionView, IndexPath, ItemIdentifierType) -> NSCollectionViewItem?
    public typealias SupplementaryViewProvider =
        (NSCollectionView, NSCollectionView.SupplementaryElementKind, IndexPath) -> (NSView & NSCollectionViewElement)?

    private weak var collectionView: NSCollectionView?
    private let itemProvider: ItemProvider
    private var current = NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>()

    public var supplementaryViewProvider: SupplementaryViewProvider?

    public init(collectionView: NSCollectionView, itemProvider: @escaping ItemProvider) {
        self.collectionView = collectionView
        self.itemProvider = itemProvider
        super.init()
        collectionView.dataSource = self
    }

    open func snapshot() -> NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> {
        return current
    }

    open func apply(_ snapshot: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>,
                    animatingDifferences: Bool = true, completion: (() -> Void)? = nil) {
        current = snapshot
        collectionView?.reloadData()
        completion?()
    }

    open func itemIdentifier(for indexPath: IndexPath) -> ItemIdentifierType? {
        guard indexPath.count == 2, indexPath[0] >= 0, indexPath[0] < current.numberOfSections else { return nil }
        return current.itemIdentifier(atSectionIndex: indexPath[0], item: indexPath[1])
    }

    open func indexPath(for itemIdentifier: ItemIdentifierType) -> IndexPath? {
        guard let section = current.sectionIdentifier(containingItem: itemIdentifier),
              let sectionIndex = current.indexOfSection(section),
              let item = current.itemIdentifiers(inSection: section).firstIndex(of: itemIdentifier) else { return nil }
        return IndexPath(item: item, section: sectionIndex)
    }

    open func sectionIdentifier(for index: Int) -> SectionIdentifierType? {
        let sections = current.sectionIdentifiers
        return sections.indices.contains(index) ? sections[index] : nil
    }

    open func index(for sectionIdentifier: SectionIdentifierType) -> Int? {
        return current.indexOfSection(sectionIdentifier)
    }

    // MARK: NSCollectionViewDataSource

    @objc open func numberOfSections(in collectionView: NSCollectionView) -> Int {
        return current.numberOfSections
    }

    @objc open func collectionView(_ collectionView: NSCollectionView, numberOfItemsInSection section: Int) -> Int {
        guard section >= 0, section < current.numberOfSections else { return 0 }
        return current.numberOfItems(atSectionIndex: section)
    }

    @objc open func collectionView(_ collectionView: NSCollectionView,
                                   itemForRepresentedObjectAt indexPath: IndexPath) -> NSCollectionViewItem {
        guard let identifier = itemIdentifier(for: indexPath),
              let item = itemProvider(collectionView, indexPath, identifier) else {
            fatalError("NSCollectionViewDiffableDataSource: no item for \(indexPath)")
        }
        return item
    }

    @objc(collectionView:viewForSupplementaryElementOfKind:atIndexPath:)
    open func collectionView(_ collectionView: NSCollectionView,
                             viewForSupplementaryElementOfKind kind: NSCollectionView.SupplementaryElementKind,
                             at indexPath: IndexPath) -> NSView {
        return supplementaryViewProvider?(collectionView, kind, indexPath) ?? NSView()
    }
}
