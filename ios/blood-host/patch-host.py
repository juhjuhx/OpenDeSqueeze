"""Minimal patch of exact Blood v0.0.26 host for app external events.

Fail closed if upstream source differs. Original Anomaly MIT notice retained
in the archive's third-party licenses directory.
"""
from pathlib import Path
import sys

root = Path(sys.argv[1])
header = root / "pkg/ui/ios/BloodViewController.h"
source = root / "pkg/ui/ios/BloodViewController.m"

def replace_once(s, old, new):
    if s.count(old) != 1:
        raise RuntimeError(f"unexpected pinned host text: {old[:100]}")
    return s.replace(old, new, 1)

h = header.read_text()
h = replace_once(h, "- (instancetype)initWithSnapshotURL:(NSURL *)url;",
    "- (instancetype)initWithSnapshotURL:(NSURL *)url;\n"
    "- (void)postExternalCode:(uint32_t)code payload:(NSData *)payload NS_SWIFT_NAME(postExternalCode(_:payload:));")
header.write_text(h)
m = source.read_text()
m = replace_once(m, "@property(nonatomic) CGSize size;",
    "@property(nonatomic) NSMutableDictionary<NSNumber *, NSData *> *odsPending;\n"
    "- (void)odsPost:(uint32_t)code payload:(NSData *)payload;\n"
    "- (void)odsFlush;\n@property(nonatomic) CGSize size;")
m = replace_once(m, "    _input = [[UITextField alloc] initWithFrame:CGRectZero];",
    "    _odsPending = [NSMutableDictionary dictionary];\n"
    "    _input = [[UITextField alloc] initWithFrame:CGRectZero];")
m = replace_once(m, "    if (_handle && _renderer && CGSizeEqualToSize(_size, size) && _scale == scale) return;",
    "    if (_handle && _renderer && CGSizeEqualToSize(_size, size) && _scale == scale) { [self odsFlush]; return; }")
m = replace_once(m, "    [self send:Resize mods:0 a:fixed(size.width) b:fixed(size.height) text:nil];",
    "    [self send:Resize mods:0 a:fixed(size.width) b:fixed(size.height) text:nil];\n    [self odsFlush];")
m = replace_once(m, "- (void)point:(uint32_t)kind at:(CGPoint)p {",
    """// One latest value per known field, bounded and flushed on initial layout/resume.
- (void)odsPost:(uint32_t)code payload:(NSData *)payload {
    if (code < 101 || code > 103 || payload.length > 16384 || !NSThread.isMainThread) return;
    _odsPending[@(code)] = [payload copy];
    [self odsFlush];
}
- (void)odsFlush {
    for (NSNumber *key in @[@101, @102, @103]) {
        NSData *value = _odsPending[key];
        if (value && [self send:1000 mods:0 a:key.intValue b:0 text:value]) [_odsPending removeObjectForKey:key];
    }
}
- (void)point:(uint32_t)kind at:(CGPoint)p {""")
m = replace_once(m, "@implementation BloodViewController {\n    NSURL *_url;",
    "@implementation BloodViewController {\n    NSURL *_url;\n    BloodSurface *_odsSurface;")
m = replace_once(m, "    BloodSurface *surface = [[BloodSurface alloc] initWithFrame:CGRectZero];",
    "    BloodSurface *surface = [[BloodSurface alloc] initWithFrame:CGRectZero];\n    _odsSurface = surface;")
m = replace_once(m, "- (void)viewDidLoad {\n    [super viewDidLoad];",
    "- (void)postExternalCode:(uint32_t)code payload:(NSData *)payload {\n"
    "    [self loadViewIfNeeded];\n    [_odsSurface odsPost:code payload:payload];\n}\n"
    "- (void)viewDidLoad {\n    [super viewDidLoad];")
source.write_text(m)
