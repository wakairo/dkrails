# DkRails

DkRailsは、Ruby on Railsのアプリケーションのテストまたは開発をするためのツールセットです。
RailsやRailsが依存するものをローカル環境にインストールすることなく使用できます。
[Docker](https://www.docker.com/)を活用し、Railsプロジェクトのための隔離されたコンテナ環境を作成します。


## DkRailsを利用するメリット

- **ローカル環境の汚染防止**: RailsやRailsが依存するものをローカルにインストールする必要がありません。
- **迅速なセットアップ**: Dockerがインストールされていれば、すぐに開発を開始できます。
- **一貫性と再現性のある環境**: 隔離されたコンテナが依存関係の競合を防ぐため、チーム開発にも最適です。
- **安全かつ自在な実験**: 異なるバージョンや設定を安全にテストできます。


## 機能

DkRailsは以下のコマンドを提供します。

- **`dkrails-new`**: `rails new`のラッパーとして、新しいRailsアプリケーションを作成します。\
  **使用方法**: `dkrails-new RAILS_VERSION APP_PATH [OPTIONS]`

- **`dkrails-new-plus`**: DkRailsを用いた新しいRailsアプリケーションの開発のための典型的なセットアップを一度に行います。\
  **使用方法**: `dkrails-new-plus RAILS_VERSION APP_PATH [OPTIONS]`

- **`dkrails-init`**: 既存のRailsアプリケーションに対して、DkRailsの標準的な設定ファイル一式を生成します。\
  **使用方法**: `dkrails-init [OPTIONS]`

- **`dkrails-run`**: プロジェクトローカルなランタイムディレクトリを持つ単一のRailsコンテナ内で任意のコマンドを実行します。\
  **使用方法**: `dkrails-run COMMAND [ARG...]`

- **`dkrails-compose`**: `docker compose`のラッパーとして、プロジェクトのCompose環境を操作します。\
  **使用方法**: `dkrails-compose [GLOBAL_OPTIONS] COMMAND [COMMAND_OPTIONS]`

- **`dkrails-cmpexe`**: プロジェクトのCompose環境のRailsコンテナ内で任意のコマンドを実行します。\
  **使用方法**: `dkrails-cmpexe COMMAND [ARG...]`

- **`dkrails-apply-dockerfile`**: 設定されたDockerfileからカスタムRailsイメージを再ビルドし、Composeの`rails-app`コンテナが既に存在する場合は、新しいイメージから再生成します。\
  **使用方法**: `dkrails-apply-dockerfile`


## インストール

### 事前準備

DkRailsにはDocker CLI（`docker`）が必要です。また、生成されるモード3用のコンフィグレーションを利用するには、Docker Engine 25.0以降およびDocker Compose 2.20.2以降（`docker compose`）が必要です。
DkRailsにはPOSIX互換のホスト環境とLinuxコンテナが必要です。WindowsのネイティブシェルとWindowsコンテナはサポートしていません。
現在、DkRailsの動作テストは[Docker Engine](https://docs.docker.com/engine/install/)でのみ行っています。Docker DesktopやDocker互換CLIを提供するその他の環境でも動作する可能性はありますが、テストされていません。

以下のコマンドでDocker CLIと、モード3を利用する場合は加えてDocker Composeのバージョンを、確認してください。

```sh
docker --version
docker compose version
```

DkRailsは`sudo`を付けずに`docker`を実行するため、ユーザーがDockerを直接利用できる必要があります。LinuxのDocker Engineでは、[rootlessモード](https://docs.docker.com/engine/security/rootless/)を使用するか、Dockerの[インストール後の手順](https://docs.docker.com/engine/install/linux-postinstall/)に従ってユーザーを`docker`グループへ追加してください。

> **警告:** `docker`グループへの所属は、ホスト上のrootレベルの権限を与えます。信頼できるユーザーのみを追加するようにしてください。

DkRailsはDockerのrootlessモードとユーザー名前空間の再マッピング（userns-remap）を検出し、生成ファイルと共有gemボリュームの所有者がホストユーザーになるように、コンテナの実行ユーザーを調整します。ユーザー名前空間の再マッピング環境では、Railsの実行およびボリュームの初期化において再マッピングを無効化しますが、その他のComposeサービスにはDockerデーモンの再マッピング設定が適用されます。詳細は[Docker User Namespace Remapping](#)を参照してください。

Rootlessモードでない場合は、DkRailsはボリュームのアクセス権を初期化するための補助イメージ（デフォルトでは`busybox:latest`）へのアクセスが必要です。イメージの取得（pull）が制限されている環境では、[`DKRAILS_VOLUME_INIT_IMAGE`](#dkrails_volume_init_image)に、その環境で利用可能な信頼できるイメージを設定してください。

> **注意:** Dockerのインストールやセキュリティ設定の負担が大きいと感じる場合には、[PmRails](https://github.com/wakairo/pmrails)をご利用ください。Podmanを利用するPmRailsでも、DkRailsとほとんど同じ方法でRailsアプリ開発ができます。

### DkRailsのインストール

以下の例のように、任意の場所にDkRailsをダウンロードします。

```sh
mkdir -p ~/.var
cd ~/.var
git clone https://github.com/wakairo/dkrails.git
```

DkRailsの`bin`ディレクトリをシステムのPATH環境変数に追加します。
以下は、bashを使用している場合の例です。

```sh
echo 'export PATH="$HOME/.var/dkrails/bin:$PATH"' >> ~/.bashrc
exec $SHELL -l
```

### （オプション）エイリアスの設定

DkRailsには、よく使われるコマンドを短く書くためのエイリアスを定義した`aliases`ファイルが同梱されています。

これを読み込むと、以下のようなコマンドを

```sh
dkrails-cmpexe bin/rails console
```

次のように短く書けます。

```sh
dkrails-crails console
```

エイリアスをインストールするには、シェルのスタートアップスクリプトにファイル内容を追記し、シェルを再ロードします。bashの場合は以下のようになります。

```sh
cat ~/.var/dkrails/aliases >> ~/.bashrc
exec $SHELL -l
```

これにより、以下のエイリアスが追加されます。

```sh
# dkrails aliases
alias dkrails-rrails='dkrails-run bin/rails'
alias dkrails-crails='dkrails-cmpexe bin/rails'
```


## 使用方法

DkRailsには主に3つの使い方（モード）があります。

1. **新しいRailsアプリケーションの作成のみ** — コンテナ内で`rails new`を実行します。
2. **単一のRailsコンテナでの作成と開発** — 日常開発でのRails関連コマンドの実行で`dkrails-run`を使用します。
3. **Composeを使った作成と開発** — `.dkrails/compose.yaml`と`dkrails-compose`を使用してマルチコンテナ環境（Rails + データベース + Seleniumなど）を操作します。

これらのモードは同じ構成要素を共有しており、自由に組み合わせることができます。

- カスタムRailsコンテナイメージ（`.dkrails/Dockerfile`）は、マルチコンテナ構成の有無に関わらず使用できます。
- マルチコンテナ構成（`.dkrails/compose.yaml`）は、カスタムRailsコンテナイメージの有無に関わらず使用できます。
- `dkrails-init`は`Dockerfile`と`compose.yaml`の両方を生成しますが、必要なものだけを残して利用できます。

### 新規作成時のRailsバージョン指定

`dkrails-new`と`dkrails-new-plus`は、RubyGemsからRailsをインストールしてから`rails new`を実行します。
`8.1`のような記号を含まない数値だけの指定は`'~> 8.1.0'`へ自動展開され、互換性のあるRails 8.1.xの最新リリースがインストールされてアプリケーションが生成されます。
自動展開を避ける場合は、厳密なバージョン固定なら`'= 8.1.0'`のように、明示的なRubyGems requirementを渡してください。

### 1. 新しいRailsアプリケーションの作成のみ

アプリケーションの初期生成のみDkRailsで行い、開発等は別環境で行う場合には、こちらの使い方をご利用ください。
`dkrails-new`は`rails new`のラッパーであり、`rails new`とほとんど同じように振る舞います。

一時ディレクトリに移動します。例えば、以下のように作成して移動します。

```sh
mkdir -p ~/tmp
cd ~/tmp
```

以下の例のように、使用したいRailsバージョンと`rails new`のオプションを指定して新しいRailsアプリケーションを作成します。

```sh
dkrails-new 8.1 sample_app1 --database=postgresql
```

> **注意:** `8.1`のような数値のみの指定は`'~> 8.1.0'`に自動展開されます。バージョンを厳密に指定する場合は`'= 8.1.0'`を使用してください（[詳細](#新規作成時のrailsバージョン指定)）。

### 2. 単一のRailsコンテナでの作成と開発

Railsを動かす単一のコンテナを使ってDkRailsで開発を続ける場合には、こちらの使い方をご利用ください。
gemはDkRailsが管理するgemストアにインストールされるため、
ホスト側のRuby環境に影響を与えずに開発を行えます。

> **注意:** モード2は、主にSQLiteを使用する開発を想定しています。アプリケーションでPostgreSQL、MySQL、MariaDB、Selenium、またはその他の連携サービスが必要な場合は、代わりに[モード3: Composeを使った作成と開発](#3-composeを使った作成と開発)を利用してください。

#### `dkrails-new-plus`を利用した新しいRailsアプリケーションの作成

一時ディレクトリに移動します。例えば、以下のように作成して移動します。

```sh
mkdir -p ~/tmp
cd ~/tmp
```

`dkrails-new-plus`を使って新しいRailsアプリケーションを作成します。

```sh
dkrails-new-plus 8.1 sample_app2
```

> **注意:** `8.1`のような数値のみの指定は`'~> 8.1.0'`に自動展開されます。バージョンを厳密に指定する場合は`'= 8.1.0'`を使用してください（[詳細](#新規作成時のrailsバージョン指定)）。

なお、`dkrails-new-plus`ではアプリケーション名の後に`rails new`のオプションを指定できます。

また、`dkrails-new-plus`は以下の処理を自動で実行します。

- 新しいRailsアプリケーションを作成する
- `.gitignore`に`/.dkrails/var/`と`/.dkrails/config.local`を追加する

#### Railsコマンドの実行

作成したアプリケーションのディレクトリに移動します。

```sh
cd sample_app2
```

Railsのコマンドを実行するには`dkrails-run`を使用します。
例えばサーバーを起動するには、以下のコマンドを実行します。

```sh
dkrails-run bin/rails server -b 0.0.0.0
```

サーバーが立ち上がったら、ウェブブラウザで`http://localhost:3000/`にアクセスします。

#### その他のコマンドの実行例

```sh
# bundleによるgemのインストールの実行
dkrails-run bundle install

# データベースのマイグレーションの実行
dkrails-run bin/rails db:migrate
# または、エイリアスを使用した場合
dkrails-rrails db:migrate

# Railsコンソールの開始
dkrails-run bin/rails console
# または、エイリアスを使用した場合
dkrails-rrails console
```

> **ヒント:** `.dkrails/Dockerfile`を追加することで、このモードで使用されるRailsコンテナイメージをカスタマイズできます。カスタムイメージの利用にComposeは必須ではありません。詳細は[Railsコンテナイメージのカスタマイズ](#railsコンテナイメージのカスタマイズ)を参照してください。

### 3. Composeを使った作成と開発

DkRailsを用いて、Railsとデータベース、Seleniumブラウザ、またはその他のサービスを別々のコンテナとしてまとめて立ち上げたい場合には、こちらの使い方をご利用ください。

このモードでは、Compose環境を「使い捨てのコンテナ」ではなく、「長く使い続けるワークスペース」と考えてください。
通常は一度立ち上げ (up) 、稼働中に多くの`exec`コマンドを実行し、作業を中断したいときには停止 (stop) し、再開するときには起動 (start) し、最終的に不要になったら破棄 (down) します。

このモデルには重要なルールが1つあります。Composeを使って作業している間は、Rails関連コマンドを`dkrails-run`ではなく、`dkrails-cmpexe ...`を通じて実行してください。
`dkrails-run`は隔離されたコンテナで実行するため、Composeによって管理されているデータベースやSelenium、その他のサービスと通信することができません。

#### プロジェクトの準備

まず、新しいRailsアプリケーションを作成します。例えば以下のように作成します。

```sh
mkdir -p ~/tmp
cd ~/tmp
dkrails-new-plus 8.1 sample_app3 --database=postgresql
```

> **注意:** `8.1`のような数値のみの指定は`'~> 8.1.0'`に自動展開されます。バージョンを厳密に指定する場合は`'= 8.1.0'`を使用してください（[詳細](#新規作成時のrailsバージョン指定)）。

次に、作成したアプリケーションのディレクトリへ移動し、DkRails設定ファイル一式を生成します。

```sh
cd sample_app3
dkrails-init --database=postgresql
```

`--database`を指定すると、`dkrails-init`は対応するデータベース用のサービスを含む`compose.yaml`を生成します。
サポートされているのは `sqlite3`（デフォルト）、`postgresql`、`mysql`、`trilogy`、`mariadb-mysql`、および `mariadb-trilogy` です。

`dkrails-init`は、`.dkrails/config`、`.dkrails/Dockerfile`、および`.dkrails/compose.yaml`を生成します。
これらのファイルは独立して使用することも、組み合わせて使用することもできます。詳細は[設定のセクション](#設定)を参照してください。
また、`test/application_system_test_case.rb`が存在する場合はそれにパッチを当て、Composeが提供するSeleniumコンテナをシステムテストが利用できるようにします。

> **ヒント:** `dkrails-init`は複数回実行しても問題ありません。設定ファイルが既に存在する場合、既存の編集済みの内容が保持され、新しく生成された内容は`.dkrails-init`という接尾辞のついた別ファイルに書き出されます。

> **ヒント:** このモード3でも`.dkrails/Dockerfile`は必須ではありません。`.dkrails/compose.yaml`のみが存在する場合、DkRailsはプロジェクト固有のRailsコンテナイメージをビルドする代わりに公式の`ruby`イメージを使用します。

#### 日常開発でのCompose環境の操作

通常の作業の流れは以下のとおりです。

1. `dkrails-compose up -d --wait`で環境を立ち上げます。
2. 環境稼働中に`dkrails-cmpexe ...`で作業を行います。
3. 中断したいときは`dkrails-compose stop`で環境を一時停止します。
4. `dkrails-compose start --wait`で環境を再開します。
5. 作業が完了したら`dkrails-compose down`で環境を破棄します。

まずは以下のコマンドを実行します。

```sh
dkrails-compose up -d --wait
```

プロジェクトを初めて使用するとき、`.dkrails/compose.yaml`を変更した後、または環境がどのような状態かわからないときでも、`up`は使用できます。
サービスがまだ存在しない場合、`up`はそれらを作成します。既に存在しているが停止している場合、`up`はそれらを再開します。

環境が稼働したら、`exec`で作業を行います。

```sh
dkrails-cmpexe bundle install
dkrails-cmpexe bin/rails db:migrate
dkrails-cmpexe bin/rails console
dkrails-cmpexe bin/rails server
```

エイリアスを設定している場合、後ろ3つのコマンドを以下のように実行できます。

```sh
dkrails-crails db:migrate
dkrails-crails console
dkrails-crails server
```

コマンド単位で環境変数を確実にコンテナへ渡すには、`env`を介して実行します。例えば、test環境のデータベースマイグレーションは以下のコマンドで行えます。

```sh
dkrails-cmpexe env RAILS_ENV=test bin/rails db:migrate
```

> **注意:** DkRailsが生成するCompose設定にデータベースサービスが含まれる場合、`DATABASE_URL`環境変数が設定されます。`DATABASE_URL`が設定されている環境では、Railsは`db:create`においてdevelopmentデータベースと同時にtestデータベースを作成しないため、必要な場合は以下のように明示的に作成してください。
>
> ```sh
> dkrails-cmpexe env RAILS_ENV=test bin/rails db:create
> ```

Railsサーバーを起動した場合は、ブラウザで`http://localhost:3000/`を開いてください。

環境を破棄せずに作業を中断したい場合は、以下を実行します。

```sh
dkrails-compose stop
```

作業を再開する際は、停止した環境を以下で再開します。

```sh
dkrails-compose start --wait
```

`start`は、以前停止した環境をそのまま使いたいときに使用します。
`.dkrails/compose.yaml`を変更している場合は、現在の設定と環境を整合させるために、代わりに`dkrails-compose up -d --wait`を使用してください。

作業が完全に終わって、Composeが管理するコンテナとネットワークを削除したいときは、以下を実行します。

```sh
dkrails-compose down
```

名前付きボリュームはデフォルトで保持されるため、データベースのデータは通常の`down` / `up`サイクルでは保持されます。
ボリュームも削除してデータベースのデータを完全に消去したい場合は、以下を実行します。

```sh
dkrails-compose down -v
```

#### 参考: Composeの状態遷移

以下の図は、Compose環境の基本的なライフサイクルを示しています。

![Composeの状態遷移](images/compose_states.svg)

実務上のポイント:

- `up`は、「現在の設定に一致させる」ための汎用的なコマンドです。**Base (Not created)**または**Stopped**のいずれの状態からも環境を**Running**に移行させます。また、環境が既に**Running**の状態で実行しても安全です。
- `start`はより限定的です。既に作成済みで停止している環境を再開するだけで、ゼロから作り直すことはありません。設定が変更されていない場合は、`stop`と`start`を組み合わせるのが作業を一時停止・再開する最速の方法です。これは、`stop`がコンテナを削除せずにそのまま残すためです。
- `down`は、Composeが管理するコンテナとネットワークを削除することで、環境を破棄して**Base (Not created)** の状態に戻します。`-v`オプションを指定しない限り名前付きボリュームは残るため、通常の破棄を行ってもデータベースのデータは保持されます。


## 設定

DkRailsは以下の組み合わせによって設定されます。

1. **設定ファイル** — 複数のスコープに配置された`config`ファイル。
2. **呼び出し元で設定された環境変数** — 設定ファイルによって設定された内容を上書きします。
3. **カスタム`Dockerfile`** — `.dkrails/Dockerfile`（任意）。Railsコンテナイメージを制御します。
4. **カスタム`compose.yaml`** — `.dkrails/compose.yaml`（任意）。マルチコンテナ環境を記述します。

### 設定ファイル

DkRailsは4つのスコープから設定ファイルを読み込みます。存在しないファイルや読み取れないファイルは黙ってスキップされます。後のスコープが前のスコープを上書きします。

| スコープ      | パス                                                  | 典型的な用途                                              |
| ------------- | ----------------------------------------------------- | --------------------------------------------------------- |
| System        | `/etc/dkrails/config`（`DKRAILS_SYS_CONF`で上書き可） | システム管理者が設定するデフォルト                        |
| User          | `${XDG_CONFIG_HOME:-${HOME}/.config}/dkrails/config`  | このマシンでのユーザーアカウント固有のデフォルト          |
| Project       | `./.dkrails/config`                                   | プロジェクト共有の設定（Gitのコミット対象）               |
| Project-local | `./.dkrails/config.local`                             | このプロジェクトの開発者ごとの上書き設定（Gitの無視対象） |

> **ヒント:** `/etc/dkrails/config`以外のシステム設定パスを使用する場合は、`DKRAILS_SYS_CONF`環境変数を設定します（例: `export DKRAILS_SYS_CONF="/usr/local/etc/dkrails/config"`）。これは、一部のイミュータブル（不変）なディストリビューションなど、`/etc/`が読み取り専用または利用できないホストで有用です。

> **注意:** `dkrails-new-plus`はプロジェクトの`.gitignore`に`/.dkrails/var/`と`/.dkrails/config.local`の両方を追加するため、プロジェクトローカルの上書き設定はコミットされません。

#### ファイルフォーマット

各ファイルはPOSIXシェルスクリプトであり、DkRailsのエントリポイントから読み込まれます。
最も一般的な使い方は、`DKRAILS_*`変数を設定することです。例えば以下のような内容です。

```sh
# .dkrails/config
DKRAILS_PORTS="127.0.0.1:3000:3000 127.0.0.1:5000:5000"
DKRAILS_RUBY_VERSION_AT_NEW="3.4.8"
```

> **警告:** 設定ファイルは現在のシェルで直接読み込まれます（つまり実行されます）。変数設定など、信頼できる内容のみを記述してください。

### 設定用の環境変数

以下の変数は、設定ファイルへの記述、シェルでの`export`、または`dkrails-*`コマンドの前にインラインで指定（例: `DKRAILS_PORTS=127.0.0.1:8080:3000 dkrails-run bin/rails server -b 0.0.0.0`）のいずれの方法でも設定できます。

#### `:AUTO`

設定変数に`:AUTO`を設定すると、DkRailsはその変数を未設定（unset）として扱うため、通常の自動解決やデフォルト値が適用されるようになります。これは、上位の設定（システム設定やユーザー設定など）で固定値が設定されているものの、特定のプロジェクトでは自動設定の挙動に戻したいような場合に便利です。

`:AUTO`は、空文字列とは意味が異なります。`FOO=""`は明示的に空文字列を設定しますが、`FOO=":AUTO"`はDkRailsにその設定を未設定として扱わせます。

`DKRAILS_SYS_CONF`は例外で`:AUTO`をサポートしていません。これは、この変数が設定の読み込み元を制御する変数であるためです。

`:`（コロン）から始まる値は予約されています。現在は`:AUTO`のみが有効であり、その他の予約値を指定するとエラーになります。

#### `DKRAILS_RUBY_VERSION`

`dkrails-run`および`dkrails-compose`で使用されるRubyバージョンを選択します。未設定の場合、DkRailsはプロジェクトルートの`.ruby-version`からバージョンを読み取ります。詳細なルールについては、[使用するRubyバージョンの決定の仕方](#使用するrubyバージョンの決定の仕方)を参照してください。

```sh
DKRAILS_RUBY_VERSION="3.3.7"
```

#### `DKRAILS_RUBY_VERSION_SUFFIX`

`dkrails-run`および`dkrails-compose`で使用するRubyイメージタグに、任意のサフィックスを追加します。値は空文字列、または`-bookworm`や`-slim-bookworm`のように先頭の区切り文字を含む文字列である必要があります。

```sh
DKRAILS_RUBY_VERSION_SUFFIX="-bookworm"
```

例えば、`DKRAILS_RUBY_VERSION="3.3.7"`かつ`DKRAILS_RUBY_VERSION_SUFFIX="-bookworm"`の場合、`ruby:3.3.7-bookworm`が選択されます。デフォルトは空文字列です。

#### `DKRAILS_RUBY_VERSION_AT_NEW`

新しいRailsアプリケーションを**生成する**際（`dkrails-new`および`dkrails-new-plus`）に使用されるRubyバージョンを選択します。デフォルトは`latest`です。`latest`に依存するのではなく、生成時の環境を特定のRubyリリースに固定したい場合に使用します。

```sh
# `latest`の代わりにRuby 3.4.8を使用して、新しいRails 8.1アプリケーションを生成する
DKRAILS_RUBY_VERSION_AT_NEW=3.4.8 dkrails-new-plus 8.1 sample_app
```

> **注意:** プロジェクト生成時の安定性を最大化するため、これらのコマンドは常に公式の`ruby`イメージを使用し、`DKRAILS_RUBY_VERSION_SUFFIX`は意図的に無視しています。

#### `DKRAILS_PORTS`

`dkrails-run`、および`dkrails-compose`内の`rails-app`サービスの公開ポートマッピングを設定します。複数のマッピングはスペースで区切ります。

デフォルトでは、DkRailsは公開されるホスト側ポートをIPv4のループバックアドレスにバインドします。そのため、Railsはホストからはアクセスできますが、通常は他のマシンからはアクセスできません。

```sh
DKRAILS_PORTS="127.0.0.1:3000:3000"
```

よく使う例（コマンドの前にインラインで指定）:

```sh
# コンテナのポート3000をホストのポート3001に公開する（引き続きローカルのみ）
DKRAILS_PORTS="127.0.0.1:3001:3000" dkrails-run bin/rails server -b 0.0.0.0

# 別のマシンから接続する必要がある場合に、特定のLANアドレスで公開する
DKRAILS_PORTS="192.168.1.10:3001:3000" dkrails-run bin/rails server -b 0.0.0.0

# ポートを一切公開せずにコマンドを実行する
DKRAILS_PORTS= dkrails-run bin/brakeman
```

> **警告:** `3001:3000`のようにホストIPを省略すると、すべてのホストIPアドレスでポートが公開されます。ローカル開発のみで使う場合は`127.0.0.1:`を、意図的にリモートアクセスを受け付ける場合は明示的なホストIPを指定することを推奨します。

頻繁には使わないかもしれませんが、Dockerは、ポート範囲（`127.0.0.1:1234-1236:1234-1236`）、ホスト側ポートの自動割り当て（`127.0.0.1::3000`。`5000`のようにホストIPを伴わない指定では、すべてのホストIPアドレス上で自動割り当て）、複数マッピング（`"127.0.0.1:3001:3000 127.0.0.1::5000"`）にも対応しています。自動割り当てされたポートは、コンテナの実行中に`docker port <container>`で確認できます。

#### `DKRAILS_PROJECT_NAME`

プロジェクト名を上書きします。DkRailsはこの名前を`docker compose`のプロジェクト名（`-p`フラグ）と、プロジェクト固有のイメージリポジトリ名の一部として使用します。未設定の場合、DkRailsはカレントディレクトリのベース名からプロジェクト名を導出します（小文字化し、小文字英数字とアンダースコアにサニタイズし、16文字に切り詰めます）。

> **注意:** サニタイズと16文字への切り詰めにより異なるディレクトリ名から同じプロジェクト名が導出されることがあります。ディレクトリ名が似たプロジェクトを複数扱う場合は、Composeリソースやプロジェクト固有イメージの名前の衝突を避けるため、`DKRAILS_PROJECT_NAME`を明示的に設定してください。

```sh
DKRAILS_PROJECT_NAME="sample_app"
```

#### `DKRAILS_DOCKERFILE`

プロジェクトのDockerfileへのパスです。デフォルトは`.dkrails/Dockerfile`です。ファイルが存在する場合、`dkrails-run`と`dkrails-compose`はプロジェクト固有のイメージ（`dkrails-${DKRAILS_PROJECT_NAME}`）をビルドして使用します。存在しない場合は、公式の`ruby`イメージが直接使用されます。詳細は[Railsコンテナイメージのカスタマイズ](#railsコンテナイメージのカスタマイズ)を参照してください。

#### `DKRAILS_BUILD_CONTEXT`

`docker build`へビルドコンテキストとして渡すディレクトリへのパスです。デフォルトは`.dkrails/build_context`です。Dockerfileの`COPY`と`ADD`のコピー元は、このディレクトリを基準に解決されます。

> **警告:** ビルドコンテキスト内のファイルは、通常のGit管理対象となるビルド入力であり、機密情報を含まないことを前提としています。認証情報などの機密情報はビルドコンテキスト内に置かないことを推奨します。

#### `DKRAILS_COMPOSE_FILE`

プロジェクトのCompose設定ファイルへのパスです。デフォルトは`.dkrails/compose.yaml`です。`dkrails-compose`はこのファイルが存在することを必要とし、存在しない場合はエラーで終了します。

#### `DKRAILS_GEM_HOME_ABI`

`GEM_HOME`用の共有ボリュームの名前に使われるABIサフィックスを上書きします。
この設定変数は、C言語拡張（native extension）の互換性に関わる複雑な問題へ対処するために設けられています。
ほとんどのユーザーは未設定のままで構いません。
詳細は[自動Gem共有](#自動gem共有)を参照してください。

#### `DKRAILS_VOLUME_INIT_IMAGE`

Dockerのrootlessモード以外では、DkRailsは共有`GEM_HOME`ボリュームのアクセス権を初期化するために、このイメージを使用します。
デフォルトは`busybox:latest`です。これは、root権限で走りうる処理を最小限に抑えるために選定された軽量な補助イメージです。
この設定項目は、ほとんどのユーザーは未設定のままで大丈夫ですが、
イメージのpullが制限されている環境では、`ruby:latest`など、その環境で利用が許可されているイメージを設定してください。
指定するイメージには`/bin/sh`、`chmod`、および`chown`が必要です。

> **警告:** Dockerのrootlessモード以外では、ボリュームの所有権を初期化するため、コンテナ内のユーザーがrootの状態でこの補助イメージは実行されます。DkRailsは、このコンテナに厳しい制限を設けています（ネットワークなし、ルートファイルシステムは読み取り専用、権限昇格なし、`CHOWN`ケーパビリティのみ）。しかしそれでも、`DKRAILS_VOLUME_INIT_IMAGE`には信頼できるイメージを指定してください。根本的にこのroot権限での実行を避けるには、Dockerのrootlessモードを利用するか、デフォルトがrootlessであるPodmanを用いる[PmRails](https://github.com/wakairo/pmrails)を使用してください。

### Railsコンテナイメージのカスタマイズ

`.dkrails/Dockerfile`が存在する場合、`dkrails-run`（および`dkrails-compose`内の`rails-app`サービス）は、公式の`ruby`イメージの代わりに、`dkrails-${DKRAILS_PROJECT_NAME}:${DKRAILS_RUBY_VERSION}${DKRAILS_RUBY_VERSION_SUFFIX}`という名前のプロジェクト固有のイメージをビルドして使用します。これにより、Railsアプリケーションが必要とするシステムパッケージ、ネイティブビルドツール、またはその他の依存関係を事前にインストールできます。

`dkrails-init`は、`--database`で選択されたデータベースエンジンに合わせた実用的なDockerfileを生成します。生成されたDockerfileは、ビルド引数として`DKRAILS_RUBY_VERSION`と`DKRAILS_RUBY_VERSION_SUFFIX`の両方を受け取り、`FROM ruby:${DKRAILS_RUBY_VERSION}${DKRAILS_RUBY_VERSION_SUFFIX}`で使用します。もちろん自分で一から書くことも可能です。

デフォルトでは、Railsプロジェクトディレクトリ全体ではなく、`.dkrails/build_context/`のみをビルドコンテキストとして使用します。`COPY`や`ADD`で必要なファイルはこのディレクトリへ置くか、必要に応じて`DKRAILS_BUILD_CONTEXT`へ別のディレクトリを設定してください。プロジェクトツリー全体を意図的にビルドへ公開する場合に限り、`.`を設定してください。その際には、`.dkrails/var/`は、認証情報やキャッシュデータを含む可能性があるため（[`.dkrails`ディレクトリの管理](#dkrailsディレクトリの管理)を参照）、機密情報とともに`.dockerignore`で除外してください。

カスタムDockerfileは、モード2とモード3の両方でオプションです。モード2では、Composeを使用せずに単一のRailsコンテナをカスタマイズできます。

Dockerfileやそのビルドコンテキストを変更した後は、以下のコマンドで変更を反映します。

```sh
dkrails-apply-dockerfile
```

このコマンドはイメージを再ビルドし、以後の`dkrails-run`で利用できるようにします。Composeの`rails-app`コンテナが既に存在する場合は、新しいイメージから再生成してCompose環境を起動します。

### Compose設定のカスタマイズ

`.dkrails/compose.yaml`が存在する場合、`dkrails-compose`はそれをDkRails内部のComposeファイルと自動生成されたオーバーレイ（`rails-app`サービス用に`DKRAILS_PORTS`のマッピングを含む）の上に重ね合わせます。マージ順序は以下のとおりで、後のファイルが前のファイルを上書きします。

1. DkRailsの内部ベース（`share/compose.base.yaml`）。
2. Dockerモード別の上書き設定（`share/compose.mode-*.yaml`。検出されたDockerの実行形態に応じて、`normal`、`userns-remap`、`rootless`のいずれかが動的に選択されます）。
3. 自動生成されたオーバーレイ。
4. ユーザーの`.dkrails/compose.yaml`。

`dkrails-init`は、選択されたデータベース用のサービス（SQLite3の場合は不要）とシステムテスト用のSeleniumサービスを含む`compose.yaml`を生成します。以下の要件を満たす限り、このファイルは自由にカスタマイズしたり、置き換えたりできます。

> **重要:** このファイルでは、ホスト側の相対パス（例: `./log`）を使用しないでください。Composeは、最初のファイル（DkRails内部のベースComposeファイル）を基準に相対パスを解決するためです。代わりに、変数展開後に絶対パスとなるように指定してください。例えば、現在のプロジェクト内のパスを指定する場合には、パスの先頭に`${PWD}`を付けてください（例: `${PWD}/log`）。

> **重要:** このファイルを変更または置き換える際には、**Railsコンテナのサービス名として必ず`rails-app`を使用してください**。DkRailsの内部コマンドや自動生成される設定は、このサービス名を前提に機能します。

> **注意:** `rails-app`サービスの`volumes`または`environment`の設定に関して、設定値を追加するのではなく、完全に上書きしてしまうと、自動Gem共有が機能しなくなる原因となります。これらをカスタマイズする必要がある場合は、`share/compose.base.yaml`を確認し、DkRails内部で必要となるマッピングを維持するようにしてください。


## `.dkrails` — ローカルディレクトリとコンテナ内の環境変数

DkRailsは、キャッシュ、設定、状態情報などのプロジェクト固有の実行時ファイルを、プロジェクトディレクトリ直下の`.dkrails/var/`というディレクトリの中で管理します。
インストール済みgemは、Dockerの名前付きボリュームで別途管理されます。詳細は[自動Gem共有](#自動gem共有)を参照してください。
また、コンテナ内で稼働するプロセスが`.dkrails/var/`内へのパスを使用するよう、各種環境変数を設定します。
この設計により、ホスト側のユーザー環境を汚さず、また、プロジェクトのローカル状態のリセットも簡単にできます。

以下の表は、環境変数とプロジェクト内のディレクトリとの対応関係を示しています。

| 環境変数（コンテナ内） | プロジェクト内のパス（リポジトリルート基準） | 用途                                                                               |
| ---------------------- | -------------------------------------------: | ---------------------------------------------------------------------------------- |
| `HOME`                 |                          `.dkrails/var/home` | プロセスのHOME。各種ツールが、ファイル名がドット（.）で始まるファイルを書き込む。  |
| `XDG_CACHE_HOME`       |                         `.dkrails/var/cache` | ツールのキャッシュ                                                                 |
| `XDG_CONFIG_HOME`      |                        `.dkrails/var/config` | ユーザーごとの設定ファイル                                                         |
| `XDG_DATA_HOME`        |                         `.dkrails/var/share` | 一部のツールが使用する補助的なデータファイル                                       |
| `XDG_STATE_HOME`       |                         `.dkrails/var/state` | 一部のツールが使用する状態情報ファイル                                             |

### この設計の利点

- **クリーンさ:** ホストユーザーの`~/.gem`、`~/.bundle`などの個人用ファイルに影響を与えません。
- **分離性:** プロジェクトの状態がローカルに閉じるため、簡単にリセットできます。

### `.dkrails`ディレクトリの管理

- **Git:** `.dkrails/var/`はリポジトリにコミットしないでください。`dkrails-new-plus`は`.gitignore`へ`.dkrails/var/`を自動的に追加します。
- **リセット:** `.dkrails/var/`は安全に削除できます。プロジェクトローカルのキャッシュ、設定、状態情報に問題が発生した場合は、`rm -rf .dkrails/var`を実行した後、DkRailsコマンドを通常どおりに再実行してください。
- **セキュリティ:** `.dkrails/`に認証情報やキャッシュデータが含まれる可能性があるため、マルチユーザー環境では自分以外が読み取れないようにしてください（例: `chmod -R go-rwx .dkrails`）。


## 機密情報の取り扱い

DkRails自体は、機密情報を安全に保存・管理するシークレットストアを提供しません。以下は実践的な開発指針であり、完全なセキュリティモデルを意図したものではありません。開発用の認証情報には最小権限を付与してください。平文の機密情報は、コミットしたり、画面やログへ出力したりしないでください。

### ID連携による短期認証情報を優先する

利用できる場合は、長期間有効なアクセスキーは保存せず、代わりにIDフェデレーションやSSOを利用してください。

例えば、RailsコンテナイメージにAWS CLI v2をインストールし、IAM Identity Centerのプロファイルを事前に設定します。その後、コンテナ内からサインインします。

```sh
dkrails-cmpexe aws sso login --profile my-dev
```

`.dkrails/compose.yaml`の`rails-app`サービスにある`environment`ブロックへ`AWS_PROFILE: my-dev`を追加すると、Railsは自動的にそのプロファイルを選択します。これにより、AWS SDK for Rubyはアプリケーションコードへキーを埋め込むことなく、一時的な認証情報を取得できます。

```ruby
s3 = Aws::S3::Client.new(region: "ap-northeast-1")
```

> **注意:** SSOでも機密性のあるトークンが`.dkrails/var/home/.aws/sso/cache`にキャッシュされます。このディレクトリを保護し、最小権限の開発用プロファイルを使用してください。また、適宜`dkrails-cmpexe aws sso logout`を実行してください。詳細は[AWS SDK for Rubyの認証ガイド](https://docs.aws.amazon.com/sdk-for-ruby/v3/developer-guide/credentials.html)を参照してください。

### ファイルベースのCompose secretsを優先する

モード3では、[Compose secrets](https://compose-spec.github.io/compose-spec/09-secrets.html)を使用することで、コンテナの環境変数やイメージに機密情報を含めずに済みます。それぞれの機密情報は、その利用を明示したサービスだけに読み取り専用ファイルとして提供されます。

```yaml
services:
  rails-app:
    environment:
      API_KEY_FILE: /run/secrets/api_key
    secrets:
    - api_key

secrets:
  api_key:
    file: "${XDG_CONFIG_HOME:-${HOME:?HOME is not set}/.config}/dkrails/projects/${DKRAILS_PROJECT_NAME}/secrets/api_key"
```

> **注意:** 機密情報の参照元ファイルは、ホスト上に平文で残ります。Compose secretsは暗号化された保存領域ではなく、値を読み取れるサービスを制限する機能です。

参照元ファイルはリポジトリの外に置いてください。その親ディレクトリのモードを`0700`に、ファイル自体のモードを`0600`に設定してください。SELinux環境でアクセスを拒否された場合は、[SELinuxに関する注意点](#selinuxに関する注意点)を参照してください。また、機密情報の値をコマンド引数やシェル履歴に残さないでください。

Railsは、値をプロセスの環境変数に置かず、ファイルから直接読み取れます。

```ruby
api_key = File.read(ENV.fetch("API_KEY_FILE")).chomp
```

### 必要な場合に限り`env_file`を使用する

本番プラットフォームが機密情報を環境変数として受け取る場合（Herokuなど）、モード3では`env_file`を使って同じ形式をローカルでも再現できます。envファイルはリポジトリの外に置き、その親ディレクトリのモードを`0700`に、ファイル自体のモードを`0600`に設定してください。環境変数は、コンテナの`inspect`結果、診断情報、ログなどを通じて漏えいしやすいため、可能な場合はファイルベースのCompose secretsを優先して利用してください。

```yaml
services:
  rails-app:
    env_file:
    - "${XDG_CONFIG_HOME:-${HOME:?HOME is not set}/.config}/dkrails/projects/${DKRAILS_PROJECT_NAME}/rails-app.env"
```

開発環境ではファイルから、本番環境では環境変数から機密情報を受け取れるようにする場合、`*_FILE`変数が未設定のときに限り、通常の環境変数へフォールバックしてください。`*_FILE`が設定されていても参照先のファイルを読み取れない場合は、別の値を暗黙的に使用せず、アプリケーションを直ちにエラー終了させてください。

```ruby
def read_secret(name)
  path = ENV["#{name}_FILE"]
  path ? File.read(path).chomp : ENV.fetch(name)
end
```

### 非機密データの保存にプロジェクトローカル領域を利用する

非機密のコードやデータを取得するためだけに認証情報が必要な場合は、ホスト上で取得し、その結果を`.dkrails/var/share/`または`.dkrails/var/home/`に保存できます。コンテナは、認証情報自体は受け取ることなく、`XDG_DATA_HOME`または`HOME`を通してその結果へアクセスできます。

> **警告:** `.dkrails/var/`を長期的な機密情報の主な保存場所にしないでください。プロジェクト外の機密情報用ディレクトリの利用を推奨します。一時的な機密情報を`.dkrails/var/`内に置く必要がある場合は、アクセス権を制限し、ビルドコンテキストやバックアップからは除外してください。また、不要になった時点で削除してください。

`.gitignore`に`.dkrails/var/`が含まれていることを確認し、なければ追加してください。ただし、`.gitignore`は、誤ってコミットすることを防ぐためのものであり、セキュリティ境界ではないことに注意してください。

### その他の事項

#### 開発チームメンバーへの配布

平文の機密情報を含むファイル（例えば`.env`ファイルなど）は絶対にコミットしないでください。機密情報をファイルやチャットメッセージで直接やり取りするのではなく、代わりに1Password CLIやAWS Secrets Manager、SOPSなどのツールを使用し、各開発者がローカルで機密情報を取得・復号するようにしてください。

#### ローカルエミュレーター

本物のクラウドへ接続する必要性がない場合は、エミュレーターの利用を推奨します。多くの主要クラウドサービスでは公式のローカルエミュレーターが提供されているため、まずそのサービスに公式ツールがないかを確認してください。なおAWSについては、有名な非公式ツールとして、[Motoのサーバーモード](https://docs.getmoto.org/en/latest/docs/server_mode.html)があります。

> **警告:** ローカルの接続先とダミーの認証情報を明示的に設定してください。本物の認証情報はエミュレーターに絶対に渡さないでください。接続情報が欠落している場合は、本物のサービスへ暗黙的にフォールバックさせることなく、エラー終了させてください。


## 自動Gem共有

DkRailsは、インストール済みgemを、`GEM_HOME`としてマウントされるDockerの名前付きボリュームに自動的に保存します。
通常、この仕組みを意識する必要はありません。この仕組みは裏方として、繰り返し実行される`bundle install`を速くし、gemの互換性があるプロジェクト間でgemが重複して保存されることを減らします。

インストール済みgemは、以下の両方が一致する場合に再利用されます。

1. 解決されたRubyバージョン。
2. `GEM_HOME`のApplication Binary Interface（ABI）サフィックス。

ボリューム名には`dkrails-gem_home-u1000-g1000-3.4.8`のようにホストユーザーのUID/GIDが含まれるため、gemの保存領域は所有ユーザーごとに分離されます。Dockerのrootlessモード以外では、DkRailsは新しいボリュームを作成する際に`DKRAILS_VOLUME_INIT_IMAGE`を使用して、そのUID/GIDに合わせてボリュームのアクセス権を初期化します。

ABIサフィックスのないボリュームは、公式RubyイメージのABIを使用します。公式Rubyイメージだけを一貫して使っている場合は、何も意識しなくても本機能は自動的に問題なく機能します。

異なるイメージやホストプラットフォームを混在させる場合の基本ルールは、**ABIサフィックスが同じであれば、C言語拡張（native extension）の互換性が必ずある**ようにすることです。

`DKRAILS_GEM_HOME_ABI`が未設定の場合、DkRailsはイメージタグからABIサフィックスを自動的に導出します。具体的には、先頭の数値のRubyバージョン部分とその直後の`-`があればそれらを取り除きます。そしてそれ以外の文字列は、互換性のないgemストアを過度にまとめないように残します。例えば、`3.4.8-trixie`は`trixie`になります。

つまり、`DKRAILS_RUBY_VERSION_SUFFIX="-bookworm"`を設定すると、通常は共有`GEM_HOME`ボリュームにもABIサフィックス`bookworm`が付きます。

もしこの自動導出が用途や目的に合わない場合や、gemストアを手動で分割・統合したい場合は、設定ファイルでこの値を上書きしてください。

```sh
# .dkrails/config

# 特定のABIサフィックスを使用する
DKRAILS_GEM_HOME_ABI="alpine3.22"

# または、サフィックスなしの公式RubyイメージABIボリュームを使用する
DKRAILS_GEM_HOME_ABI=""
```

これらのgemストアの管理には`docker volume`を使用します。`docker volume ls`で一覧を見られます。リセットするには対象のボリュームを以下のように削除します。

```sh
docker volume rm dkrails-gem_home-u1000-g1000-3.4.8-trixie
```

すでに使用しているRubyバージョンにおいて、公式RubyイメージのABIに変更があった場合は、C言語拡張を含むgemが再ビルドされるよう、そのRubyバージョンのサフィックスなしボリュームを削除してください。


## 使用するRubyバージョンの決定の仕方

DkRailsは、カレントディレクトリにある`.ruby-version`ファイルの有無と内容に基づいて、使用するRubyバージョンを決定します。

### `.ruby-version`を参照するコマンド

以下のコマンドは、`.ruby-version`を読んでRubyバージョンを決定します。

- `dkrails-run`
- `dkrails-compose`

（`dkrails-new`および`dkrails-new-plus`は、生成対象のプロジェクト自体がまだなく、当然`.ruby-version`も存在しないため、代わりに`DKRAILS_RUBY_VERSION_AT_NEW`を使用します。）

### `.ruby-version`の有無による挙動の違い

- **`.ruby-version`が有る場合:**
  ファイルの1行目からRubyバージョンを抽出し、対応するコンテナイメージを使用します。

- **`.ruby-version`が無い場合:**
  イメージタグのRubyバージョン部分として`latest`をデフォルトとして使用します。

### 対応するバージョン記述

DkRailsは`.ruby-version`の**1行目**に含まれる`MAJOR.MINOR.PATCH`形式のバージョン文字列を探し、
最初に見つかったものを使用します。

対応している記述例:

- `3.2.2`
- `ruby-4.0.1`（数値部分の`4.0.1`が抽出されます）

1行目に`MAJOR.MINOR.PATCH`形式の文字列が見つからない場合、コマンドはエラーで終了します。
コンテナイメージの選択において曖昧さを無くし、再現性を保つために、このような仕様にしています。

### コンテナイメージとの関係

`.ruby-version`から抽出した文字列は、コンテナイメージタグのRubyバージョン部分として使用されます。DkRailsは、設定されている場合にはさらに`DKRAILS_RUBY_VERSION_SUFFIX`を付け加えます。

> `ruby:<major.minor.patch><DKRAILS_RUBY_VERSION_SUFFIX>`

デフォルトのサフィックスなしの場合:

> `.ruby-version`: `3.2.2` -> `ruby:3.2.2`

`DKRAILS_RUBY_VERSION_SUFFIX="-bookworm"`の場合:

> `.ruby-version`: `3.2.2` -> `ruby:3.2.2-bookworm`

DkRailsは、バージョンの正規化や互換性チェックは行いません。

### Rubyバージョンの変更

`.ruby-version`内のバージョンを変更すると、DkRailsが使用するコンテナイメージも切り替わります。

共有`GEM_HOME`ボリュームはRubyバージョンごとに分かれるため、Rubyバージョンを変更した場合、通常はインストールされるgemも自動的に分離されます。イメージやプラットフォームのABIも変化する場合については、[自動Gem共有](#自動gem共有)を参照してください。

バージョン変更後にキャッシュ、設定、または状態ファイルが原因で問題が発生した場合でも、`.dkrails/var/`内のプロジェクトローカルな状態は安全に削除（リセット）することができます。

> **ヒント:** 設定ファイルや環境変数で`DKRAILS_RUBY_VERSION`を設定することで、決定されるバージョンを明示的に上書きすることもできます。詳細は[設定用の環境変数](#設定用の環境変数)を参照してください。


## 制限事項

DkRailsは、軽量かつ動作が予測しやすいDockerラッパーとして設計されています。
単純さと透明性を保つため、DkRailsにはいくつかの前提やトレードオフが存在します。

### セキュリティサンドボックスとしては使用不可

DkRailsは開発用の依存関係を隔離するためにコンテナを使用しますが、信頼できないコードを安全に実行するためのセキュリティサンドボックスでは**ありません**。悪意のある攻撃を封じ込められる設計にはなっていません。信頼できないリポジトリの評価にはDkRailsは使用せず、代わりに使い捨てのVMを利用してください。

### Dockerのユーザー名前空間の再マッピング（User Namespace Remapping）

Dockerのユーザー名前空間の再マッピング（userns-remap）が有効な場合、DkRailsは、単発実行のDockerコンテナ、Composeの`rails-app`サービス、およびボリュームのアクセス権を初期化する補助コンテナにおいて、この再マッピングを無効にします。データベースやSeleniumなど、その他のComposeサービスについては、Dockerデーモンのユーザー名前空間の設定がそのまま維持されます。

これは意図的な挙動です。DkRailsは、プロジェクトディレクトリ内に生成されたファイルがホストユーザーの所有になることを優先しています。現在、プロジェクトごとにこの挙動を無効化（オプトアウト）する設定はありません。これらのコンテナに対する再マッピングの無効化が許容できない環境では、Dockerのrootlessモード、または、デフォルトがrootlessであるPodmanを用いる[PmRails](https://github.com/wakairo/pmrails)を使用してください。

### コンテナの実行ユーザー

ホスト側のファイルの所有権を維持するため、DkRailsはRailsコンテナを、Dockerのrootlessモードでは「コンテナ内のrootユーザー」として実行し、それ以外では「ホストの数値UIDとプライマリGID」を使用して実行します。rootlessモード以外では、そのUIDに対応するユーザー名がイメージ内に定義されていないことがあり、シェルプロンプトに`I have no name!`と表示される場合があります。UIDをユーザーとして解決できない場合、OpenSSHがエラー終了してしまい、これによりBundlerがSSH経由でGitの依存関係を取得できなくなる可能性があります。

したがって、必要な場合は、ホストのUIDに対応するユーザーを定義したカスタムイメージを使用してください。（ただし、DkRailsの実行時のユーザー選択は、Dockerfileの`USER`命令を常に上書きします。）この問題を根本的に避けるには、Dockerのrootlessモードを推奨します。また、rootless Podmanで`--userns=keep-id`を使用してホストユーザーにより近い対応付けを行う[PmRails](https://github.com/wakairo/pmrails)はこの問題を回避できるもう1つの選択肢です。

### コンテナからのホストサービスへの接続

Podman版のPmRailsとは異なり、DkRailsはデフォルトでは`host.docker.internal`を追加しません。Docker Desktop環境ではこのホスト名が自動的に提供される場合がありますが、すべてのDocker環境で一貫して使えるわけではありません。

LinuxのDocker Engineにおいて、`host-gateway`マッピングは、すでに到達可能なホストのゲートウェイに対して、安定した既知のホスト名を単に与えるだけのものです。ルーティングやファイアウォールのルールを変更するものではなく、セキュリティ境界でもありません。

しかし、このような予測可能な名前を提供することは、偶発的なアクセスを容易にし、コンテナ内に侵入した悪意のあるコードによる探索の手間を省く結果にも繋がります。そのため、DkRailsはこのマッピングを完全なオプトイン（明示的な追加設定）としています。これは限定的な多層防御（defense-in-depth）として機能し、また、ホスト上のサービスへの依存が暗黙のうちに持ち込まれることも防ぎます。

PostgreSQL、MySQL、Seleniumなどの連携サービスを使用する場合は、モード3（Docker Compose）を使用して、それらのサービスがDkRailsが管理する再現可能な環境内で実行されるようにするのが推奨されるアプローチです。どうしてもサービスをホスト上で実行しなければならない場合は、`.dkrails/compose.yaml`に以下を追加してください。

```yaml
services:
  rails-app:
    extra_hosts:
    - "host.docker.internal=host-gateway"
```

ホスト側のサービスは、Dockerのブリッジネットワークから到達可能なアドレスでリッスンしている必要があり、ホストのファイアウォールも接続を許可している必要があります。特に、ネイティブのLinux Docker Engineでは、`127.0.0.1`にのみバインドされたサービスには到達できない場合があります。

### リモートDockerデーモンは非対応

DkRailsは、プロジェクトディレクトリやその他のローカルパスを、バインドマウントのソース（参照元）としてDockerに渡します。Dockerはこれらのパスを、Docker CLIを実行しているマシン上ではなく、デーモンが稼働しているホスト上で解決します。そのため、リモートDockerコンテキストや、SSHまたはTCP経由などのリモート`DOCKER_HOST`エンドポイントには対応していません。

### SELinuxに関する注意点

SELinuxが有効になっているシステムでは、マウントされたホストのディレクトリがコンテナ内から書き込み不可になることがあります。

- DkRailsは、Railsプロジェクトディレクトリのマウントに対して`:z`や`:Z`のオプションを自動的には付与しません。
- DkRailsは、自身の補助的なマウント（読み取り専用のDkRailsエントリポイントやライブラリのマウントなど）にSELinuxのリラベル（ラベルの付け直し）を適用する場合があります。
- プロジェクトファイルへのアクセスが拒否される場合、SELinuxのコンテキストを、`chcon`で一時的に調整するか、`semanage`と`restorecon`で永続的に調整してください。
- これは、SELinuxのセキュリティポリシーが知らない間に弱められることを避けるための意図的な仕様です。


## コントリビューション

[コントリビューションガイド](CONTRIBUTING.md)を参照してください。
