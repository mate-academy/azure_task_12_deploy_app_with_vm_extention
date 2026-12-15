#! /bin/bash 

/opt/todoapp-venv/bin/python manage.py migrate
/opt/todoapp-venv/bin/python manage.py runserver 0.0.0.0:8080

