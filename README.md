# Terraform, Kubernetes & GitOps — Lesson 8

Цей проєкт демонструє побудову повного CI/CD пайплайну з використанням Terraform, Jenkins, ECR, Helm та Argo CD.

У ньому реалізовано:

- Автоматичне створення AWS інфраструктури (VPC, EKS, ECR, S3 backend, DynamoDB).

- Деплой Jenkins та Argo CD у кластер Kubernetes за допомогою Helm.

- Автоматизовану збірку та пуш Docker-образів у ECR.

- Оновлення Helm-чарту через Jenkins.

- Continuous Delivery за допомогою Argo CD, який підхоплює зміни з Git та автоматично синхронізує кластер.


## Структура проєкту
```
lesson-8-9/
│
├── main.tf                  # Головний файл для підключення модулів
├── backend.tf               # Налаштування бекенду для стейтів (S3 + DynamoDB
├── outputs.tf               # Загальні виводи ресурсів
│
├── modules/                 # Каталог з усіма модулями
│   ├── s3-backend/          # Модуль для S3 та DynamoDB
│   │   ├── s3.tf            # Створення S3-бакета
│   │   ├── dynamodb.tf      # Створення DynamoDB
│   │   ├── variables.tf     # Змінні для S3
│   │   └── outputs.tf       # Виведення інформації про S3 та DynamoDB
│   │
│   ├── vpc/                 # Модуль для VPC
│   │   ├── vpc.tf           # Створення VPC, підмереж, Internet Gateway
│   │   ├── routes.tf        # Налаштування маршрутизації
│   │   ├── variables.tf     # Змінні для VPC
│   │   └── outputs.tf  
│   ├── ecr/                 # Модуль для ECR
│   │   ├── ecr.tf           # Створення ECR репозиторію
│   │   ├── variables.tf     # Змінні для ECR
│   │   └── outputs.tf       # Виведення URL репозиторію
│   │
│   ├── eks/                      # Модуль для Kubernetes кластера
│   │   ├── eks.tf                # Створення кластера
│   │   ├── aws_ebs_csi_driver.tf # Встановлення плагіну csi drive
│   │   ├── variables.tf     # Змінні для EKS
│   │   └── outputs.tf       # Виведення інформації про кластер
│   │
│   ├── jenkins/             # Модуль для Helm-установки Jenkins
│   │   ├── jenkins.tf       # Helm release для Jenkins
│   │   ├── variables.tf     # Змінні (ресурси, креденшели, values)
│   │   ├── providers.tf     # Оголошення провайдерів
│   │   ├── values.yaml      # Конфігурація jenkins
│   │   └── outputs.tf       # Виводи (URL, пароль адміністратора)
│   │ 
│   └── argo_cd/             # ✅ Новий модуль для Helm-установки Argo CD
│       ├── jenkins.tf       # Helm release для Jenkins
│       ├── variables.tf     # Змінні (версія чарта, namespace, repo URL тощо)
│       ├── providers.tf     # Kubernetes+Helm.  переносимо з модуля jenkins
│       ├── values.yaml      # Кастомна конфігурація Argo CD
│       ├── outputs.tf       # Виводи (hostname, initial admin password)
│		    └──charts/                  # Helm-чарт для створення app'ів
│ 	 	    ├── Chart.yaml
│	  	    ├── values.yaml          # Список applications, repositories
│			    └── templates/
│		        ├── application.yaml
│		        └── repository.yaml
└── charts/
    └── django-app/
        ├── templates/
        │   ├── deployment.yaml
        │   ├── service.yaml
        │   ├── configmap.yaml
        │   └── hpa.yaml
        ├── Chart.yaml
        └── values.yaml     # ConfigMap зі змінними середовища
```

## Швидкий старт
### Передумови
Передумови

AWS CLI з налаштованими credentials
```
    Terraform >= 1.0
    kubectl >= 1.30
    Helm >= 3
```

Jenkins (встановлений у кластері через Helm)
Argo CD (встановлений у кластері через Helm)

Доступ до AWS акаунту з правами на створення EKS/ECR/VPC


### Крок 1: Підготовка
Клонуйте або створіть директорію lesson-5

Скопіюйте всі файли згідно зі структурою

ВАЖЛИВО: Змініть `bucket_name` в main.tf і `bucket` в backend.ff на унікальне ім'я

```shell
    cd lesson-8-9
    terraform init
    terraform plan
    terraform apply
```

Результат:

- Створений кластер EKS у VPC

- Створений ECR репозиторій

- Налаштований S3 backend та DynamoDB для зберігання стейтів

### Крок 2: Деплой Jenkins через Helm (Terraform модуль)

- Jenkins встановлюється у Kubernetes за допомогою Helm релізу `(modules/jenkins)`.

- Налаштований для роботи з Kubernetes агентами (Kaniko).

```shell
    kubectl get pods -n jenkins
    kubectl get svc -n jenkins
```

### Крок 3: Деплой Argo CD через Helm (Terraform модуль)

- Argo CD встановлюється у Kubernetes (modules/argo_cd).

- Отримати початковий пароль адміністратора:

```shell
    kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
```

- Доступ здійснюється через LoadBalancer або port-forward.

### Крок 4: CI/CD пайплайн (Jenkinsfile)
Pipeline реалізує:

1. Checkout коду з Git.

2. Build & Push Docker-образу в Amazon ECR за допомогою Kaniko.

3. Оновлення Helm-чарту (charts/django-app/values.yaml з новим тегом образу).

4. Commit & Push змін у Git (main).

5. Argo CD Sync автоматично застосовує зміни у кластері.

### Крок 5: Перевірка деплою
```shell
    kubectl get pods
    kubectl get svc django-app
    kubectl get hpa
```

Результат:

- Django застосунок задеплоєний у Kubernetes.

- Доступний через LoadBalancer external IP.

- HPA масштабує поди (2–6 при >70% CPU).

- Оновлення автоматично розгортаються через Argo CD після коміту у Git.


## Опис модулів
### S3-Backend модуль
Модуль `s3-backend` створює інфраструктуру для зберігання Terraform state:
**Компоненти:**
- S3 Bucket з версіюванням та шифруванням
- DynamoDB таблиця для блокування state файлів
- Lifecycle політика для автоматичного очищення старих версій
- Блокування публічного доступу для безпеки

### VPC модуль
Модуль vpc створює мережеву інфраструктуру:

**Компоненти:**

- VPC з CIDR блоком 10.0.0.0/16
- 3 публічні підмережі (10.0.1.0/24, 10.0.2.0/24, 10.0.3.0/24)
- 3 приватні підмережі (10.0.4.0/24, 10.0.5.0/24, 10.0.6.0/24)
- Internet Gateway для публічного доступу
- 3 NAT Gateway для приватних підмереж
- Route Tables та їх асоціації

### ECR модуль
Модуль ecr створює репозиторій для Docker образів:

**Компоненти:**

- ECR Repository з автоматичним скануванням
- Lifecycle політика для управління образами
- Repository політика для контролю доступу


### EKS
Модуль eks для Kubernetes:

- Кластер EKS
- Node Group (EC2 t3.medium)
- IAM роли для кластера та нод
- Теги для сабнетів (LoadBalancer support)

### Jenkins
Модуль jenkins для Jenkins:

- Helm реліз Jenkins

- Агент Kaniko для збірки Docker-образів

- Доступ через LoadBalancer

### Argo CD
Модуль agro_cd для Agro CD

- Helm реліз Argo CD

- Налаштовані Application + Repository ресурси

- Слідкує за Git і синхронізує зміни автоматично

## Helm чарт Django

Deployment — запускає Django з ECR образу

Service — LoadBalancer, доступ іззовні

ConfigMap — змінні середовища (DB, SECRET_KEY, DEBUG)

HPA — автоскейлінг від 2 до 6 реплік при 70% CPU

--- 
Примітка: Для роботи HPA необхідний metrics-server. Його можна встановити пізніше:
```shell
    helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/
    helm upgrade --install metrics-server metrics-server/metrics-server -n kube-system
```
