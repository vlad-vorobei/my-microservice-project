# Terraform Infrastructure Project - Lesson 5

Цей проєкт демонструє створення базової AWS інфраструктури за допомогою Terraform з використанням модульної архітектури.

## Структура проєкту
```
lesson-5/
│
├── main.tf                  # Головний файл для підключення модулів
├── backend.tf               # Налаштування бекенду для стейтів (S3 + DynamoDB)
├── outputs.tf               # Загальне виведення ресурсів
├── README.md                # Документація проєкту
│
└── modules/                 # Каталог з усіма модулями
    │
    ├── s3-backend/          # Модуль для S3 та DynamoDB
    │   ├── s3.tf            # Створення S3-бакета
    │   ├── dynamodb.tf      # Створення DynamoDB
    │   ├── variables.tf     # Змінні для S3
    │   └── outputs.tf       # Виведення інформації про S3 та DynamoDB
    │
    ├── vpc/                 # Модуль для VPC
    │   ├── vpc.tf           # Створення VPC, підмереж, Internet Gateway
    │   ├── routes.tf        # Налаштування маршрутизації
    │   ├── variables.tf     # Змінні для VPC
    │   └── outputs.tf       # Виведення інформації про VPC
    │
    └── ecr/                 # Модуль для ECR
        ├── ecr.tf           # Створення ECR репозиторію
        ├── variables.tf     # Змінні для ECR
        └── outputs.tf       # Виведення URL репозиторію ECR
```

## Швидкий старт
### Передумови
AWS CLI налаштовано з відповідними credentials

Terraform >= 1.0 встановлено

Доступ до AWS акаунту з правами на створення ресурсів

### Крок 1: Підготовка
Клонуйте або створіть директорію lesson-5

Скопіюйте всі файли згідно зі структурою

ВАЖЛИВО: Змініть `bucket_name` в main.tf і `bucket` в backend.ff на унікальне ім'я

```terraform
variable "bucket_name" {
  default = "your-unique-name-terraform-state-bucket"  # Змініть це!
}
```

```terraform
terraform {
  backend "s3" {
    bucket = "your-unique-name-terraform-state-bucket" # Змініть це!
  }
}
```

### Крок 2: Перша ініціалізація (без backend)
```shell
  #Перейдіть в директорію проєкту
cd lesson-5

# Тимчасово перейменуйте backend.tf
mv backend.tf backend.tf.disabled

# Ініціалізуйте Terraform
terraform init
```

### Крок 3: Створення інфраструктури
```shell
  # Перевірте план
terraform plan

# Застосуйте зміни
terraform apply
```

### Крок 4: Налаштування remote backend
```shell
  # Поверніть backend.tf
mv backend.tf.disabled backend.tf

# Повторно ініціалізуйте з backend
terraform init

# Terraform запитає про міграцію state
# Відповідайте: yes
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

## Видалення інфраструктури:
```shell
  terraform destroy  # Видалення всіх ресурсів
```
