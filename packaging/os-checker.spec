%global debug_package %{nil}

Name:           os-checker
Version:        0.1.0
Release:        1
Summary:        Linux OS compatibility analyzer and report generator
License:        MulanPSL-2.0
URL:            https://atomgit.com/openeuler/os-compat-analyzer
Source0:        %{name}-%{version}.tar.gz

BuildRequires:  golang >= 1.21
Requires:       rpm

%description
os-checker collects kernel and userspace ABI features (syscalls, exported
kernel symbols and CRCs, shared-library symbols, and RPM packages) from a
running Linux system. It compares two snapshots and generates a standalone,
offline HTML compatibility report.

%prep
%autosetup -n %{name}-%{version}

%build
export CGO_ENABLED=0
export GOFLAGS=-mod=vendor
go build -trimpath -buildvcs=false -ldflags="-s -w" -o %{name} .

%install
install -d %{buildroot}%{_bindir}
install -m 0755 %{name} %{buildroot}%{_bindir}/%{name}

%files
%{_bindir}/%{name}
%doc docs/design/prd.md

%changelog
* Thu Dec 03 2026 yangzhao_kl <yangzhao1@kylinos.cn> - 0.1.0-1
- Initial RPM package