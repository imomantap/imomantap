<!-- LOVABLE:BEGIN -->

> [!IMPORTANT]
> This project is connected to [Lovable](https://lovable.dev). Avoid rewriting
> published git history — force pushing, or rebasing/amending/squashing commits
> that are already pushed — as it rewrites history on Lovable's side and the
> user will likely lose their project history.
>
> Commits you push to the connected branch sync back to Lovable and show up in
> the editor, so keep the branch in a working state.

<!-- LOVABLE:END -->

## Patient registration
- Provision patient profiles and patient roles atomically through the auth signup trigger calling `public.handle_new_user`; never trust signup metadata for privileged roles, so registrations remain visible for staff approval without granting staff access.
- Staff approval and patient password resets use authenticated server functions with staff and patient-only target checks; approval confirms only synthetic phone-email accounts because they cannot receive confirmation emails.
- The patient list route renders an Outlet for nested patient detail URLs so the detail page is not hidden by its parent list.
