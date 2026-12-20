# AgroMind — Project Decisions

This document records important decisions agreed upon during project planning and development.

## Decision 1 — Project Name

**Decision:** AgroMind

**Tagline:** Think Smarter. Farm Better.

The name is a working academic project identity. Commercial branding and trademark checks are outside the current development scope.

## Decision 2 — Project Location

**Decision:** D:\AgroMind

All source code, configuration files and project documentation will be maintained in this directory.

## Decision 3 — Development Duration

**Decision:** Approximately 12 weeks, with 25 hours of work per week.

The schedule is a target and may be adjusted based on implementation and testing requirements.

## Decision 4 — Backend Technology

**Decision:** Python with Flask.

Flask will handle application routes, business logic and API endpoints.

## Decision 5 — Database Technology

**Decision:** MySQL with PyMySQL.

Normal SQL queries will be used for the main database operations. SQLAlchemy ORM will not be introduced without discussion and agreement.

## Decision 6 — Initial User Roles

**Decision:** Two initial roles.

- Administrator
- Farmer

Additional roles will not be introduced into the initial version without discussion.

## Decision 7 — Development Environment

- Operating System: Windows
- IDE: Visual Studio Code
- Python: 3.11.9 in a virtual environment
- Database: MySQL Server 8.0.44
- Version Control: Git
- Remote Repository: GitHub

## Decision 8 — AI Development Collaboration

- ChatGPT: Main project guide, implementation support, explanations and code reviews.
- Claude: Optional independent code review and UI ideas.
- DeepSeek: Optional debugging, SQL/Python assistance and testing ideas.

Claude and DeepSeek are currently used through their chat interfaces. Coding-agent integrations are not assumed.

## Decision 9 — Project Development Approach

Development will follow this cycle:

1. Plan the feature.
2. Understand the required concepts.
3. Implement the feature.
4. Run the application.
5. Test the feature.
6. Review the implementation.
7. Update project documentation.

## Decision 10 — Security and Configuration

- Store sensitive credentials in `.env`.
- Keep `.env` excluded from Git.
- Maintain `.env.example` as a configuration template.
- Validate user input.
- Apply authentication and role-based access control.
- Avoid destructive database operations without reviewing their impact.

## Decision 11 — Frontend Approach

The initial frontend will use HTML, CSS, JavaScript and Bootstrap.

React is not part of the current agreed stack.

## Decision 12 — Architecture and Technology Flexibility

The proposed architecture and AI technologies will be evaluated during development.

Major architectural changes must be discussed before implementation.

---

**Note:** New decisions and changes should be appended to this document rather than silently replacing previous agreements.