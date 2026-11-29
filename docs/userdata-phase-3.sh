#!/bin/bash -xe
apt update -y
apt install nodejs unzip wget npm mysql-client awscli jq -y

cd /home/ubuntu
wget https://aws-tc-largeobjects.s3.us-west-2.amazonaws.com/CUR-TF-200-ACCAP1-1-91571/1-lab-capstone-project-1/code.zip
unzip code.zip -x "resources/codebase_partner/node_modules/*"
cd resources/codebase_partner
npm install aws-sdk

export AWS_DEFAULT_REGION=us-east-1
S=$(aws secretsmanager get-secret-value --secret-id Mydbsecret --query SecretString --output text)
H=$(echo "$S" | jq -r .host)
U=$(echo "$S" | jq -r .user)
P=$(echo "$S" | jq -r .password)
mysql -h "$H" -u "$U" -p"$P" STUDENTS -e "CREATE TABLE IF NOT EXISTS students(
  id INT NOT NULL AUTO_INCREMENT, name VARCHAR(255) NOT NULL, address VARCHAR(255) NOT NULL,
  city VARCHAR(255) NOT NULL, state VARCHAR(255) NOT NULL, email VARCHAR(255) NOT NULL,
  phone VARCHAR(100) NOT NULL, PRIMARY KEY (id));"

export APP_PORT=80
nohup npm start > /var/log/app.log 2>&1 &

printf '#!/bin/bash\ncd /home/ubuntu/resources/codebase_partner\nexport APP_PORT=80\nnohup npm start > /var/log/app.log 2>&1 &\n' > /etc/rc.local
chmod +x /etc/rc.local