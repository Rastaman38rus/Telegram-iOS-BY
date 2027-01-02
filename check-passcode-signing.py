"""macOS: python3 check-passcode-signing.py FINAL-SIGNED.ipa"""
import os
import plistlib
import subprocess
import sys
import tempfile
from pathlib import Path

with tempfile.TemporaryDirectory() as tmp:
    subprocess.run(['ditto', '-x', '-k', str(Path(sys.argv[1]).resolve()), tmp], check=True)
    app, = (Path(tmp) / 'Payload').glob('*.app')
    bundle = plistlib.loads((app / 'Info.plist').read_bytes())['CFBundleIdentifier']
    ent = plistlib.loads(subprocess.check_output(['codesign', '-d', '--entitlements', ':-', str(app)]))
    expected = os.environ.get('EXPECTED_BUNDLE_ID')
    if expected and bundle != expected:
        sys.exit(f'Expected {expected}, found {bundle}')
    group = 'group.' + bundle
    if group not in ent.get('com.apple.security.application-groups', []):
        sys.exit('Missing signed App Group: ' + group)
    if not ent.get('application-identifier', '').endswith('.' + bundle):
        sys.exit('Signed application-identifier does not match ' + bundle)
    print('Signed App Group and application identifier match:', bundle)
