"""Negative control: hide one certified box; the search must then fail to finish.
usage: control.py BOX PART PARTS   (exits 0 when the search fails as it should)"""
import sys, check_2c as k
boxes,tgt=k.setup(); boxes.pop(sys.argv[1])
try: k.search(boxes,tgt,int(sys.argv[2]),int(sys.argv[3]))
except AssertionError as e: print('control failed as it should:',e); raise SystemExit(0)
raise SystemExit('CONTROL PASSED: the check is not sensitive')
