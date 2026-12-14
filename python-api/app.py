import os,socket
from datetime import datetime,timezone
from flask import Flask,jsonify,request
app=Flask(__name__)
@app.get('/health')
def health(): return jsonify(status='ok',runtime='Python',version='3.12',hostname=socket.gethostname())
@app.post('/process')
def process(): return jsonify(status='processed',runtime='Python',version='3.12',hostname=socket.gethostname(),received=request.get_json(silent=True) or {},processedAt=datetime.now(timezone.utc).isoformat())
app.run(host='0.0.0.0',port=5000)
