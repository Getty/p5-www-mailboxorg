package WWW::MailboxOrg;

# ABSTRACT: Perl client for Mailbox.org API

use Moo;
use Carp qw(croak);
use WWW::MailboxOrg::API::Base;
use WWW::MailboxOrg::API::Account;
use WWW::MailboxOrg::API::Domain;
use WWW::MailboxOrg::API::Mail;
use WWW::MailboxOrg::API::Mailinglist;
use WWW::MailboxOrg::API::Blacklist;
use WWW::MailboxOrg::API::Spamprotect;
use WWW::MailboxOrg::API::Videochat;
use WWW::MailboxOrg::API::Backup;
use WWW::MailboxOrg::API::Invoice;
use WWW::MailboxOrg::API::Passwordreset;
use WWW::MailboxOrg::API::Validate;
use WWW::MailboxOrg::API::Utils;
use WWW::MailboxOrg::API::System;
use namespace::clean;

our $VERSION = '0.101';

has user => (
    is       => 'ro',
    required => 1,
);

=attr user

Mailbox.org username or email address.
B<Required>.

=cut

has password => (
    is       => 'ro',
    required => 1,
);

=attr password

Mailbox.org password.
B<Required>.

=cut

has token => (
    is      => 'rwp',
    clearer => 1,
);

=attr token

Session token (HPLS-AUTH). Set after successful login.
Managed automatically by L</login> and L</logout>.

=cut

has base_url => (
    is      => 'ro',
    default => 'https://api.mailbox.org/v1',
);

=attr base_url

Base URL for the API.
Defaults to C<https://api.mailbox.org/v1>.

=cut

around BUILDARGS => sub {
    my ( $orig, $class, @args ) = @_;
    my $args = $class->$orig( @args );

    $args->{user}     = $ENV{WWW_MAILBOXORG_USER}     if !defined $args->{user}     && defined $ENV{WWW_MAILBOXORG_USER};
    $args->{password} = $ENV{WWW_MAILBOXORG_PASSWORD} if !defined $args->{password} && defined $ENV{WWW_MAILBOXORG_PASSWORD};
    $args->{base_url} = $ENV{WWW_MAILBOXORG_BASE_URL} if !defined $args->{base_url} && defined $ENV{WWW_MAILBOXORG_BASE_URL};
    $args->{token}    = $ENV{WWW_MAILBOXORG_TOKEN}    if !defined $args->{token}    && defined $ENV{WWW_MAILBOXORG_TOKEN};

    return $args;
};

with 'WWW::MailboxOrg::Role::HTTP';

sub _set_auth_header {
    my ( $self, $headers ) = @_;
    $headers->{'HPLS-AUTH'} = $self->token if $self->token;
}

=method login

    $api->login;

Authenticate with username/password and store the session token.
Must be called before any other API call, unless a L</token> is already set.
Croaks when the API returns no session.

=cut

sub login {
    my ($self) = @_;

    my $result = $self->call( 'auth', {
        user => $self->user,
        pass => $self->password,
    } );

    if ( ref $result && $result->{session} ) {
        $self->_set_token( $result->{session} );
        return $result;
    }

    croak "Login failed: " . ( $result // 'no session returned' );
}

=method logout

    $api->logout;

End the current session.
Called on object destruction if a token is set, except during global
destruction, when the HTTP backend is already gone.

=cut

sub logout {
    my ($self) = @_;

    $self->call('deauth') if $self->token;
    $self->clear_token;
}

sub DEMOLISH {
    my ($self, $in_global_destruction) = @_;
    return if $in_global_destruction || ${^GLOBAL_PHASE} eq 'DESTRUCT';
    $self->logout if $self->token;
}

# Resource accessors

has base => (
    is      => 'lazy',
    builder => sub { WWW::MailboxOrg::API::Base->new( client => shift ) },
);

=attr base

Returns L<WWW::MailboxOrg::API::Base> for auth and search.

=cut

has account => (
    is      => 'lazy',
    builder => sub { WWW::MailboxOrg::API::Account->new( client => shift ) },
);

=attr account

Returns L<WWW::MailboxOrg::API::Account> for account management.

=cut

has domain => (
    is      => 'lazy',
    builder => sub { WWW::MailboxOrg::API::Domain->new( client => shift ) },
);

=attr domain

Returns L<WWW::MailboxOrg::API::Domain> for domain management.

=cut

has mail => (
    is      => 'lazy',
    builder => sub { WWW::MailboxOrg::API::Mail->new( client => shift ) },
);

=attr mail

Returns L<WWW::MailboxOrg::API::Mail> for email operations.

=cut

has mailinglist => (
    is      => 'lazy',
    builder => sub { WWW::MailboxOrg::API::Mailinglist->new( client => shift ) },
);

=attr mailinglist

Returns L<WWW::MailboxOrg::API::Mailinglist> for mailing list management.

=cut

has blacklist => (
    is      => 'lazy',
    builder => sub { WWW::MailboxOrg::API::Blacklist->new( client => shift ) },
);

=attr blacklist

Returns L<WWW::MailboxOrg::API::Blacklist> for blacklist management.

=cut

has spamprotect => (
    is      => 'lazy',
    builder => sub { WWW::MailboxOrg::API::Spamprotect->new( client => shift ) },
);

=attr spamprotect

Returns L<WWW::MailboxOrg::API::Spamprotect> for spam protection settings.

=cut

has videochat => (
    is      => 'lazy',
    builder => sub { WWW::MailboxOrg::API::Videochat->new( client => shift ) },
);

=attr videochat

Returns L<WWW::MailboxOrg::API::Videochat> for video chat rooms.

=cut

has backup => (
    is      => 'lazy',
    builder => sub { WWW::MailboxOrg::API::Backup->new( client => shift ) },
);

=attr backup

Returns L<WWW::MailboxOrg::API::Backup> for backup operations.

=cut

has invoice => (
    is      => 'lazy',
    builder => sub { WWW::MailboxOrg::API::Invoice->new( client => shift ) },
);

=attr invoice

Returns L<WWW::MailboxOrg::API::Invoice> for invoice access.

=cut

has passwordreset => (
    is      => 'lazy',
    builder => sub { WWW::MailboxOrg::API::Passwordreset->new( client => shift ) },
);

=attr passwordreset

Returns L<WWW::MailboxOrg::API::Passwordreset> for password reset.

=cut

has validate => (
    is      => 'lazy',
    builder => sub { WWW::MailboxOrg::API::Validate->new( client => shift ) },
);

=attr validate

Returns L<WWW::MailboxOrg::API::Validate> for email validation.

=cut

has utils => (
    is      => 'lazy',
    builder => sub { WWW::MailboxOrg::API::Utils->new( client => shift ) },
);

=attr utils

Returns L<WWW::MailboxOrg::API::Utils> for utility functions.

=cut

has system => (
    is      => 'lazy',
    builder => sub { WWW::MailboxOrg::API::System->new( client => shift ) },
);

=attr system

Returns L<WWW::MailboxOrg::API::System> for system info (hello, test).

=cut

1;

__END__

=head1 SYNOPSIS

    use WWW::MailboxOrg;

    my $api = WWW::MailboxOrg->new(
        user     => 'test@example.tld',
        password => 'secret123',
    );

    $api->login;
    my $accounts = $api->account->list;
    my $domain   = $api->domain->get(domain => 'example.com');

=head1 DESCRIPTION

WWW::MailboxOrg provides a Perl interface to the Mailbox.org API.
Uses JSON-RPC 2.0 over HTTPS with session-based authentication.

=head1 ENVIRONMENT

All environment variables are namespaced with the C<WWW_MAILBOXORG_> prefix,
reflecting the module namespace. A value passed explicitly to C<new> always
takes precedence over the corresponding environment variable.

=env WWW_MAILBOXORG_USER

Default for L</user> when not passed to C<new>.

=env WWW_MAILBOXORG_PASSWORD

Default for L</password> when not passed to C<new>.

=env WWW_MAILBOXORG_BASE_URL

Default for L</base_url> when not passed to C<new>.

=env WWW_MAILBOXORG_TOKEN

Pre-set session L</token> when not passed to C<new>. Lets you reuse an
existing session instead of calling L</login>.

=head1 SEE ALSO

L<https://api.mailbox.org/v1/doc/methods/index.html> - Mailbox.org API docs

L<mborg> - Command-line interface

=cut