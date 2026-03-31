# Task Management App

## Introduction

This is a simple task management app I built using Flutter. The focus was on creating something usable with a clean, intuitive UI that makes managing tasks straightforward.

## Features

- **CRUD operations**: Create, read, update, and delete tasks easily
- **Task dependency**: Tasks can be blocked by other tasks, creating a simple dependency chain
- **Search & filter**: Quickly find tasks with search functionality and filtering options
- **Draft persistence**: Your work-in-progress tasks are automatically saved as drafts
- **Loading state simulation**: Added some loading states to make the app feel more responsive

## Tech Used

- Flutter (for the UI framework)
- Dart (the programming language)
- Hive (for local storage of tasks)

## Track Chosen

Track B – Mobile Specialist

## AI Usage

I used AI tools like Cursor and ChatGPT to help speed up the UI development process and debug some tricky issues. While they were great for generating initial code snippets, I had to modify quite a bit of the generated code, especially around handling task dependencies and making sure draft persistence worked correctly.

## AI Mistake

One issue I ran into was with the dependency logic that the AI initially suggested. It wasn't updating the UI properly when a parent task got completed - the dependent tasks would still show as blocked even after the blocker was done. I ended up fixing this by adding a dynamic check during rendering that re-evaluates the task states each time, which solved the problem.