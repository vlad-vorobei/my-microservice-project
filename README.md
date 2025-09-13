# Terraform & Kubernetes Project - Lesson 7

Цей проєкт демонструє створення AWS інфраструктури за допомогою Terraform з використанням модульної архітектури, деплой Docker-образу в ECR та запуск Django застосунку в EKS за допомогою Helm-чарта.

## Структура проєкту
```
lesson-5/
lesson-7/
│
├── main.tf                  # Підключення модулів
├── backend.tf               # Налаштування бекенду для стейтів (S3 + DynamoDB)
├── outputs.tf               # Загальне виведення ресурсів
├── README.md                # Документація проєкту
│
├── modules/                 # Модулі Terraform
│   ├── s3-backend/          # S3 + DynamoDB для зберігання стейтів
│   ├── vpc/                 # VPC, сабнети, маршрути, NAT, IGW
│   ├── ecr/                 # ECR репозиторій
│   └── eks/                 # EKS кластер та Node Group
│
├── charts/                  # Helm чарти
│   └── django-app/
│       ├── Chart.yaml
│       ├── values.yaml
│       └── templates/
│           ├── deployment.yaml
│           ├── service.yaml
│           ├── configmap.yaml
│           └── hpa.yaml
│
├── app/                     # Django застосунок
│   ├── manage.py
│   ├── config/
│   └── staticfiles/
│
├── Dockerfile               # Docker-образ для Django
├── docker-compose.yml       # Локальний запуск (dev)
└── .env                     # Змінні середовища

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

Доступ до AWS акаунту з правами на створення EKS/ECR/VPC


### Крок 1: Підготовка
Клонуйте або створіть директорію lesson-5

Скопіюйте всі файли згідно зі структурою

ВАЖЛИВО: Змініть `bucket_name` в main.tf і `bucket` в backend.ff на унікальне ім'я

```shell
    cd lesson-7
    terraform init
    terraform plan
    terraform apply
```

Результат:

- Створений кластер EKS у VPC

- Створений ECR репозиторій

- Налаштований S3 backend та DynamoDB для зберігання стейтів


### Крок 2: Побудова і пуш Docker-образу
```shell
    # Отримати логін для ECR
    aws ecr get-login-password --region us-west-2 \
      | docker login --username AWS --password-stdin <account_id>.dkr.ecr.us-west-2.amazonaws.com
    
    # Зібрати образ
    docker build -t django-app .
    
    # Тегування та пуш
    docker tag django-app:latest <ECR_REPO_URL>:latest
    docker push <ECR_REPO_URL>:latest
```

### Крок 3: Налаштування доступу до кластеру
```shell
    aws eks update-kubeconfig --region us-west-2 --name lesson-7-eks
    kubectl get nodes
```

### Крок 4: Деплой Django у кластер
```shell
    cd charts/django-app
    helm install django .
```

Результат:

- Deployment із Django-образом

- Service типу LoadBalancer (отримує публічний IP)

- ConfigMap з env змінними

- HorizontalPodAutoscaler (2–6 реплік, >70% CPU)

### Крок 5: Перевірка
```shell
    kubectl get svc
    kubectl get pods
    kubectl get hpa
```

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
