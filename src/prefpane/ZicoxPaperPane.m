/*
 * ZicoxPaperPane - "Thermal Paper" pane at the bottom of System Settings.
 *
 * Lets the user choose the paper loaded in the Zicox CC4 (continuous, die-cut labels with gaps,
 * black mark) and the default paper size, and add or remove their own sizes. Every change is
 * written at once to the PPD of every Zicox print queue (see zcpaper.h), so the print dialog
 * and lp use it from the next job on.
 */
#import <Cocoa/Cocoa.h>
#import <PreferencePanes/PreferencePanes.h>

#include "../zcpaper.h"

#define L(s) [[NSBundle bundleForClass:[ZCPaperPane class]] localizedStringForKey:(s) value:(s) table:nil]

@interface ZCPaperPane : NSPreferencePane <NSTableViewDataSource, NSTableViewDelegate>
@end

@implementation ZCPaperPane {
  NSArray<NSString *> *_queues;
  NSString *_media;                       /* PPD choice: Continuous, Gap, MarkLeft, MarkRight */
  NSString *_defaultSize;                 /* PPD keyword */
  NSArray<NSDictionary *> *_sizes;        /* all sizes: key, text, w, h, roll, user */
  NSArray<NSDictionary *> *_userSizes;    /* the user's sizes, in order */
  int _maxWidth;                          /* widest paper (mm) of all the queues' printers */

  NSTextField *_queuesLabel, *_status, *_widthField, *_heightField;
  NSArray<NSButton *> *_mediaButtons;
  NSPopUpButton *_sizePopup;
  NSTableView *_table;
  NSButton *_rollCheck, *_addButton, *_removeButton;
  NSView *_controls;
  dispatch_queue_t _work;
}

static NSString *const kMedia[4] = { @"Continuous", @"Gap", @"MarkLeft", @"MarkRight" };

/* ------------------------------------------------------------------ view */

static NSTextField *label(NSString *s, CGFloat size, BOOL bold)
{
  NSTextField *t = [NSTextField wrappingLabelWithString:s];
  t.font = bold ? [NSFont boldSystemFontOfSize:size] : [NSFont systemFontOfSize:size];
  t.selectable = NO;
  return t;
}

static NSTextField *hint(NSString *s)
{
  NSTextField *t = label(s, NSFont.smallSystemFontSize, NO);
  t.textColor = NSColor.secondaryLabelColor;
  return t;
}

static NSTextField *mmField(id target, SEL action)
{
  NSTextField *f = [NSTextField textFieldWithString:@""];
  f.alignment = NSTextAlignmentRight;
  f.target = target;
  f.action = action;
  [f.widthAnchor constraintEqualToConstant:56].active = YES;
  return f;
}

- (NSView *)loadMainView
{
  _work = dispatch_queue_create("com.zicox.paperpane", DISPATCH_QUEUE_SERIAL);

  NSView *root = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 668, 600)];

  _queuesLabel = hint(@"");

  /* Paper type */
  NSMutableArray *radios = [NSMutableArray array];
  NSArray *titles = @[ L(@"Continuous paper (roll)"), L(@"Labels with gaps"),
                       L(@"Black mark paper, mark on the left"), L(@"Black mark paper, mark on the right") ];
  for (NSUInteger i = 0; i < 4; i++) {
    NSButton *b = [NSButton radioButtonWithTitle:titles[i] target:self action:@selector(mediaChanged:)];
    b.tag = (NSInteger)i;
    [radios addObject:b];
  }
  _mediaButtons = radios;
  NSStackView *mediaStack = [NSStackView stackViewWithViews:radios];
  mediaStack.orientation = NSUserInterfaceLayoutOrientationVertical;
  mediaStack.alignment = NSLayoutAttributeLeading;
  mediaStack.spacing = 6;

  /* Default size */
  _sizePopup = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:NO];
  _sizePopup.target = self;
  _sizePopup.action = @selector(defaultSizeChanged:);
  NSStackView *sizeRow = [NSStackView stackViewWithViews:@[ label(L(@"Default paper size:"), 13, NO), _sizePopup ]];

  /* The user's sizes */
  _table = [[NSTableView alloc] initWithFrame:NSZeroRect];
  NSTableColumn *c1 = [[NSTableColumn alloc] initWithIdentifier:@"size"];
  c1.title = L(@"Size");
  c1.width = 200;
  NSTableColumn *c2 = [[NSTableColumn alloc] initWithIdentifier:@"type"];
  c2.title = L(@"Length");
  c2.width = 260;
  [_table addTableColumn:c1];
  [_table addTableColumn:c2];
  _table.dataSource = self;
  _table.delegate = self;
  _table.usesAlternatingRowBackgroundColors = YES;
  _table.allowsMultipleSelection = YES;
  NSScrollView *scroll = [[NSScrollView alloc] initWithFrame:NSZeroRect];
  scroll.documentView = _table;
  scroll.hasVerticalScroller = YES;
  scroll.borderType = NSBezelBorder;
  [scroll.heightAnchor constraintEqualToConstant:130].active = YES;
  [scroll.widthAnchor constraintEqualToConstant:500].active = YES;

  _removeButton = [NSButton buttonWithTitle:L(@"Remove") target:self action:@selector(removeSizes:)];
  _widthField = mmField(self, @selector(addSize:));
  _heightField = mmField(self, @selector(addSize:));
  _rollCheck = [NSButton checkboxWithTitle:L(@"Continuous (any length)") target:self action:@selector(rollToggled:)];
  _addButton = [NSButton buttonWithTitle:L(@"Add") target:self action:@selector(addSize:)];
  NSStackView *addRow = [NSStackView stackViewWithViews:@[
    label(L(@"Width"), 13, NO), _widthField, label(@"mm", 13, NO),
    label(L(@"Height"), 13, NO), _heightField, label(@"mm", 13, NO), _rollCheck, _addButton ]];
  addRow.spacing = 6;

  _status = hint(@"");

  NSArray *views = @[
    _queuesLabel,
    label(L(@"Paper loaded in the printer"), 13, YES), mediaStack,
    hint(L(@"Choose “Labels with gaps” for die-cut labels: every page starts at the next label. "
           "Do not choose labels or black mark with continuous paper loaded: the printer would keep "
           "feeding paper while it looks for a gap or mark.")),
    label(L(@"Paper size"), 13, YES), sizeRow,
    label(L(@"My sizes"), 13, YES),
    hint(L(@"Your sizes are listed first in the print dialog. A size is width × height, the width "
           "being across the print head. Choose “Continuous” for a roll: the page is as long as what "
           "is printed. For labels, enter the size of one label without the gap.")),
    scroll, _removeButton, addRow, _status,
  ];
  NSStackView *stack = [NSStackView stackViewWithViews:views];
  stack.orientation = NSUserInterfaceLayoutOrientationVertical;
  stack.alignment = NSLayoutAttributeLeading;
  stack.spacing = 8;
  for (NSView *v in @[ mediaStack, sizeRow, scroll ]) [stack setCustomSpacing:14 afterView:v];
  [stack setCustomSpacing:14 afterView:views[3]];
  stack.edgeInsets = NSEdgeInsetsMake(20, 24, 20, 24);
  stack.translatesAutoresizingMaskIntoConstraints = NO;
  [root addSubview:stack];
  [NSLayoutConstraint activateConstraints:@[
    [stack.leadingAnchor constraintEqualToAnchor:root.leadingAnchor],
    [stack.trailingAnchor constraintEqualToAnchor:root.trailingAnchor],
    [stack.topAnchor constraintEqualToAnchor:root.topAnchor],
    [stack.bottomAnchor constraintLessThanOrEqualToAnchor:root.bottomAnchor],
  ]];
  for (NSTextField *t in @[ views[3], views[7], _queuesLabel, _status ])
    [t.widthAnchor constraintLessThanOrEqualToConstant:600].active = YES;
  _controls = stack;

  [self setMainView:root];
  [self mainViewDidLoad];
  return root;
}

- (void)willSelect
{
  [self reload];
}

/* ------------------------------------------------------------------ state */

/* Read the settings from the first Zicox queue's PPD. */
- (void)reload
{
  char names[ZC_MAX_QUEUES][128];
  int nq = zc_queues(names, ZC_MAX_QUEUES);
  NSMutableArray *queues = [NSMutableArray array];
  for (int i = 0; i < nq; i++) [queues addObject:@(names[i])];
  _queues = queues;

  NSMutableArray *sizes = [NSMutableArray array], *user = [NSMutableArray array];
  _media = @"Continuous";
  _defaultSize = nil;
  _maxWidth = 0;
  zc_ppd p;
  for (int i = 0; i < nq; i++)
    if (zc_queue_load(names[i], &p) == 0) {
      _maxWidth = MAX(_maxWidth, zc_ppd_max_width(&p));
      zc_ppd_free(&p);
    }
  if (_maxWidth == 0) _maxWidth = ZC_MAX_W;
  if (nq > 0 && zc_queue_load(names[0], &p) == 0) {
    char v[96];
    if (zc_ppd_get_default(&p, "zcMediaTracking", v, sizeof(v)) == 0) _media = @(v);
    if (zc_ppd_get_default(&p, "PageSize", v, sizeof(v)) == 0) _defaultSize = @(v);
    zc_size *s = calloc(ZC_MAX_SIZES, sizeof(zc_size));
    int n = zc_ppd_sizes(&p, s, ZC_MAX_SIZES);
    for (int i = 0; i < n; i++) {
      NSDictionary *d = @{ @"key": @(s[i].key), @"text": @(s[i].text), @"w": @(s[i].w), @"h": @(s[i].h),
                           @"roll": @(s[i].roll), @"user": @(s[i].user) };
      [sizes addObject:d];
      if (s[i].user) [user addObject:d];
    }
    free(s);
    zc_ppd_free(&p);
  }
  _sizes = sizes;
  _userSizes = user;
  [self refreshControls];
}

- (NSString *)titleForSize:(NSDictionary *)s
{
  int w = [s[@"w"] intValue], h = [s[@"h"] intValue];
  NSString *t = [s[@"roll"] boolValue] ? [NSString stringWithFormat:L(@"%d mm continuous"), w]
                                       : [NSString stringWithFormat:@"%d × %d mm", w, h];
  if ([s[@"user"] boolValue]) return [NSString stringWithFormat:L(@"%@ (mine)"), t];
  NSRange paren = [s[@"text"] rangeOfString:@" ("];  /* keep the inch marks of built-in sizes */
  if (paren.location != NSNotFound && ![s[@"roll"] boolValue])
    t = [t stringByAppendingString:[s[@"text"] substringFromIndex:paren.location]];
  return t;
}

- (void)refreshControls
{
  BOOL have = _queues.count > 0;
  _queuesLabel.stringValue = have
      ? [NSString stringWithFormat:L(@"These settings apply to the print queues: %@"),
                                   [_queues componentsJoinedByString:@", "]]
      : L(@"No Zicox print queue was found. Install the Zicox CC4 driver first.");
  _queuesLabel.textColor = have ? NSColor.secondaryLabelColor : NSColor.systemRedColor;

  for (NSButton *b in _mediaButtons) {
    b.state = [kMedia[b.tag] isEqualToString:_media] ? NSControlStateValueOn : NSControlStateValueOff;
    b.enabled = have;
  }

  [_sizePopup removeAllItems];
  BOOL sepDone = NO;
  for (NSDictionary *s in _sizes) {
    if (![s[@"user"] boolValue] && !sepDone && _userSizes.count) {
      [_sizePopup.menu addItem:[NSMenuItem separatorItem]];
      sepDone = YES;
    }
    NSMenuItem *it = [[NSMenuItem alloc] initWithTitle:[self titleForSize:s] action:nil keyEquivalent:@""];
    it.representedObject = s[@"key"];
    [_sizePopup.menu addItem:it];
    if ([s[@"key"] isEqualToString:_defaultSize]) [_sizePopup selectItem:it];
  }
  _sizePopup.enabled = have;

  [_table reloadData];
  for (NSControl *c in @[ _widthField, _heightField, _rollCheck, _addButton ]) c.enabled = have;
  _heightField.enabled = have && _rollCheck.state != NSControlStateValueOn;
  [self updateRemoveButton];
}

- (void)updateRemoveButton
{
  _removeButton.enabled = _queues.count > 0 && _table.selectedRowIndexes.count > 0;
}

- (void)showStatus:(NSString *)s error:(BOOL)error
{
  _status.stringValue = s ?: @"";
  _status.textColor = error ? NSColor.systemRedColor : NSColor.secondaryLabelColor;
}

/*
 * Apply a change to every Zicox queue in the background, then reload. The block edits one
 * queue's PPD and returns NO (with a message) if the change does not apply.
 */
- (void)applyChange:(BOOL (^)(zc_ppd *p, NSString **why))change done:(NSString *)doneText
{
  NSArray *queues = _queues;
  [self showStatus:L(@"Saving…") error:NO];
  _controls.alphaValue = 0.6;
  dispatch_async(_work, ^{
    NSMutableArray *errors = [NSMutableArray array];
    for (NSString *q in queues) {
      zc_ppd p;
      if (zc_queue_load(q.UTF8String, &p)) {
        [errors addObject:[NSString stringWithFormat:L(@"%@: cannot read its settings"), q]];
        continue;
      }
      NSString *why = nil;
      char err[600];
      if (!change(&p, &why)) [errors addObject:[NSString stringWithFormat:@"%@: %@", q, why]];
      else if (zc_queue_save(q.UTF8String, &p, err, sizeof(err))) [errors addObject:@(err)];
      zc_ppd_free(&p);
    }
    dispatch_async(dispatch_get_main_queue(), ^{
      self->_controls.alphaValue = 1;
      [self reload];
      if (errors.count) [self showStatus:[errors componentsJoinedByString:@"\n"] error:YES];
      else [self showStatus:doneText error:NO];
    });
  });
}

/* ---------------------------------------------------------------- actions */

- (void)mediaChanged:(NSButton *)sender
{
  NSString *m = kMedia[sender.tag];
  if ([m isEqualToString:_media]) return;
  [self applyChange:^BOOL(zc_ppd *p, NSString **why) {
    if (zc_ppd_set_default(p, "zcMediaTracking", m.UTF8String) == 0) return YES;
    *why = L(@"this driver version does not support the paper type");
    return NO;
  } done:[NSString stringWithFormat:L(@"Saved: %@."), sender.title]];
}

- (void)defaultSizeChanged:(NSPopUpButton *)sender
{
  NSString *key = sender.selectedItem.representedObject;
  if (!key || [key isEqualToString:_defaultSize]) return;
  NSString *title = sender.selectedItem.title;
  [self applyChange:^BOOL(zc_ppd *p, NSString **why) {
    if (zc_ppd_set_page_default(p, key.UTF8String) == 0) return YES;
    *why = L(@"the size is missing");
    return NO;
  } done:[NSString stringWithFormat:L(@"Saved: default size %@."), title]];
}

- (void)rollToggled:(id)sender
{
  _heightField.enabled = _rollCheck.state != NSControlStateValueOn;
}

/* Replace the user's sizes on every queue with list (dictionaries with w, h, roll). */
- (void)saveUserSizes:(NSArray<NSDictionary *> *)list done:(NSString *)doneText
{
  [self applyChange:^BOOL(zc_ppd *p, NSString **why) {
    int n = (int)list.count;
    zc_size *u = calloc((size_t)n + 1, sizeof(zc_size));
    for (int i = 0; i < n; i++) {
      u[i].w = [list[i][@"w"] intValue];
      u[i].h = [list[i][@"h"] intValue];
      u[i].roll = [list[i][@"roll"] boolValue];
    }
    zc_ppd_set_user_sizes(p, u, n);
    free(u);
    return YES;
  } done:doneText];
}

- (void)addSize:(id)sender
{
  [self.mainView.window makeFirstResponder:nil];
  BOOL roll = _rollCheck.state == NSControlStateValueOn;
  int w = _widthField.intValue, h = roll ? ZC_ROLL_LEN : _heightField.intValue;
  if (_widthField.stringValue.length == 0 || (!roll && _heightField.stringValue.length == 0)) {
    [self showStatus:roll ? L(@"Enter the width.") : L(@"Enter the width and the height.") error:YES];
    return;
  }

  int n = (int)_sizes.count, dup = -1;
  zc_size *all = calloc((size_t)n + 1, sizeof(zc_size));
  for (int i = 0; i < n; i++) {
    all[i].w = [_sizes[i][@"w"] intValue];
    all[i].h = [_sizes[i][@"h"] intValue];
  }
  char err[256];
  int r = zc_check_new_size(all, n, w, h, roll, _maxWidth, &dup, err, sizeof(err));
  free(all);
  switch (r) {
    case ZC_SIZE_BAD_WIDTH:
      [self showStatus:[NSString stringWithFormat:L(@"The width must be %d to %d mm."), ZC_MIN_W, _maxWidth] error:YES];
      return;
    case ZC_SIZE_BAD_HEIGHT:
      [self showStatus:[NSString stringWithFormat:L(@"The height must be %d to %d mm."), ZC_MIN_H, ZC_MAX_H] error:YES];
      return;
    case ZC_SIZE_DUPLICATE:
      [self showStatus:[NSString stringWithFormat:L(@"%@ is already in the list."), [self titleForSize:_sizes[dup]]]
                 error:YES];
      return;
  }

  NSDictionary *s = @{ @"w": @(w), @"h": @(h), @"roll": @(roll), @"user": @YES };
  NSMutableArray *list = [_userSizes mutableCopy];
  [list addObject:s];
  _widthField.stringValue = @"";
  _heightField.stringValue = @"";
  [self saveUserSizes:list done:[NSString stringWithFormat:L(@"Added %@."), [self titleForSize:s]]];
}

- (void)removeSizes:(id)sender
{
  NSIndexSet *rows = _table.selectedRowIndexes;
  if (!rows.count) return;
  NSMutableArray *list = [_userSizes mutableCopy];
  [list removeObjectsAtIndexes:rows];
  [self saveUserSizes:list done:L(@"Removed.")];
}

/* ------------------------------------------------------------------ table */

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tv
{
  return (NSInteger)_userSizes.count;
}

- (NSView *)tableView:(NSTableView *)tv viewForTableColumn:(NSTableColumn *)col row:(NSInteger)row
{
  NSTextField *t = [tv makeViewWithIdentifier:col.identifier owner:self];
  if (!t) {
    t = [NSTextField labelWithString:@""];
    t.identifier = col.identifier;
  }
  NSDictionary *s = _userSizes[(NSUInteger)row];
  int w = [s[@"w"] intValue], h = [s[@"h"] intValue];
  if ([col.identifier isEqualToString:@"size"])
    t.stringValue = [s[@"roll"] boolValue] ? [NSString stringWithFormat:L(@"%d mm wide"), w]
                                           : [NSString stringWithFormat:@"%d × %d mm", w, h];
  else
    t.stringValue = [s[@"roll"] boolValue] ? L(@"Continuous: as long as the content") : L(@"Fixed length");
  return t;
}

- (void)tableViewSelectionDidChange:(NSNotification *)n
{
  [self updateRemoveButton];
}

@end
