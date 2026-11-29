#!/bin/bash -xe
apt update -y
apt install nodejs unzip wget npm mysql-client awscli -y

cd /home/ubuntu
wget https://aws-tc-largeobjects.s3.us-west-2.amazonaws.com/CUR-TF-200-ACCAP1-1-91571/1-lab-capstone-project-1/code.zip
unzip code.zip -x "resources/codebase_partner/node_modules/*"
cd resources/codebase_partner
npm install aws-sdk

cat > /home/ubuntu/start.sh <<'EOF'
#!/bin/bash
export AWS_DEFAULT_REGION=us-east-1
p() { aws ssm get-parameter --name "$1" --with-decryption --query Parameter.Value --output text; }
export APP_DB_HOST=$(p /student/db/host)
export APP_DB_USER=$(p /student/db/user)
export APP_DB_PASSWORD=$(p /student/db/password)
export APP_DB_NAME=STUDENTS
export APP_PORT=80
cd /home/ubuntu/resources/codebase_partner
npm start
EOF
chmod +x /home/ubuntu/start.sh

export AWS_DEFAULT_REGION=us-east-1
H=$(aws ssm get-parameter --name /student/db/host --query Parameter.Value --output text)
U=$(aws ssm get-parameter --name /student/db/user --query Parameter.Value --output text)
P=$(aws ssm get-parameter --name /student/db/password --with-decryption --query Parameter.Value --output text)
mysql -h "$H" -u "$U" -p"$P" STUDENTS -e "CREATE TABLE IF NOT EXISTS students(
  id INT NOT NULL AUTO_INCREMENT, name VARCHAR(255) NOT NULL, address VARCHAR(255) NOT NULL,
  city VARCHAR(255) NOT NULL, state VARCHAR(255) NOT NULL, email VARCHAR(255) NOT NULL,
  phone VARCHAR(100) NOT NULL, PRIMARY KEY (id));"

nohup /home/ubuntu/start.sh > /var/log/app.log 2>&1 &
printf '#!/bin/bash\nnohup /home/ubuntu/start.sh > /var/log/app.log 2>&1 &\n' > /etc/rc.local
chmod +x /etc/rc.local