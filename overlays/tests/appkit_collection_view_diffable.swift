// NSCollectionViewDiffableDataSource: the data source answers the collection view from the last applied snapshot.
import AppKit

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let view = NSCollectionView(frame: NSRect(x: 0, y: 0, width: 200, height: 200))
var provided: [String] = []
let source = NSCollectionViewDiffableDataSource<Int, String>(collectionView: view) { _, _, identifier in
    provided.append(identifier)
    return NSCollectionViewItem()
}
check(view.dataSource === source, "init sets the collection view's data source")
check(source.numberOfSections(in: view) == 0, "empty before the first apply")

var snapshot = NSDiffableDataSourceSnapshot<Int, String>()
snapshot.appendSections([1, 2])
snapshot.appendItems(["a", "b"], toSection: 1)
snapshot.appendItems(["c"], toSection: 2)
var completed = false
source.apply(snapshot, animatingDifferences: false) { completed = true }
check(completed, "apply calls the completion")
check(source.numberOfSections(in: view) == 2, "two sections")
check(source.collectionView(view, numberOfItemsInSection: 0) == 2, "two items in the first section")
check(source.collectionView(view, numberOfItemsInSection: 5) == 0, "no items in a missing section")
check(source.itemIdentifier(for: IndexPath(item: 0, section: 1)) == "c", "item identifier by index path")
check(source.itemIdentifier(for: IndexPath(item: 3, section: 1)) == nil, "no identifier out of range")
check(source.indexPath(for: "b") == IndexPath(item: 1, section: 0), "index path by item identifier")
check(source.sectionIdentifier(for: 1) == 2 && source.index(for: 1) == 0, "section lookups")
check(source.snapshot().itemIdentifiers == ["a", "b", "c"], "snapshot returns the applied one")
_ = source.collectionView(view, itemForRepresentedObjectAt: IndexPath(item: 1, section: 0))
check(provided.last == "b", "the item provider receives the identifier")

exit(failures == 0 ? 0 : 1)
