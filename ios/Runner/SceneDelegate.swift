import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  private var privacyCover: UIView?

  override func sceneWillResignActive(_ scene: UIScene) {
    super.sceneWillResignActive(scene)
    guard let window = window, privacyCover == nil else { return }
    let cover = UIView(frame: window.bounds)
    cover.backgroundColor = UIColor(red: 0.94, green: 0.97, blue: 0.95, alpha: 1)
    cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    let label = UILabel(frame: cover.bounds)
    label.text = "证件集邮册 · 已保护私人资料"
    label.textAlignment = .center
    label.textColor = UIColor(red: 0.08, green: 0.42, blue: 0.37, alpha: 1)
    label.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    cover.addSubview(label)
    window.addSubview(cover)
    privacyCover = cover
  }

  override func sceneDidBecomeActive(_ scene: UIScene) {
    super.sceneDidBecomeActive(scene)
    privacyCover?.removeFromSuperview()
    privacyCover = nil
  }
}
