#![cfg(target_os = "ios")]

use objc2::{MainThreadMarker, rc::Retained};
use objc2_foundation::{NSArray, NSString};
use objc2_ui_kit::{UILabel, UILayoutConstraintAxis, UIStackView, UIView};

pub struct Apple(pub MainThreadMarker);

impl Apple {
    fn stack(&self, axis: UILayoutConstraintAxis, children: Vec<Retained<UIView>>) -> Retained<UIView> {
        let s = UIStackView::initWithArrangedSubviews(self.0.alloc(), &NSArray::from_retained_slice(&children));
        s.setAxis(axis);
        Retained::into_super(s)
    }
}

impl base::Platform for Apple {
    type Node = Retained<UIView>;
    fn text(&mut self, s: &str) -> Retained<UIView> {
        let label = UILabel::new(self.0);
        label.setText(Some(&NSString::from_str(s)));
        Retained::into_super(label)
    }
    fn vstack(&mut self, children: Vec<Retained<UIView>>) -> Retained<UIView> { self.stack(UILayoutConstraintAxis::Vertical, children) }
    fn hstack(&mut self, children: Vec<Retained<UIView>>) -> Retained<UIView> { self.stack(UILayoutConstraintAxis::Horizontal, children) }
}
