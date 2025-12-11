#!/bin/bash
cd ~/raspi-observer/custom-health-api
pip3 install -r requirements.txt
sudo cp systemd/health-api.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable health-api
sudo systemctl restart health-api