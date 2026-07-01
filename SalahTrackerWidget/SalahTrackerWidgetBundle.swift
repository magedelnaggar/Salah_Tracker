import WidgetKit
import SwiftUI

@main
struct SalahTrackerWidgetBundle: WidgetBundle {
    var body: some Widget {
        SalahTrackerWidget()
        SalahLiveActivity()
    }
}
