In order to install java `lsp` and `debug` support, do the following:

  1. Install java-21 seperatly as java-25:
    ```zsh
    sudo pacman -S jdk21-openjdk
    ```
  2. Install jdtls (java Language server):
    ```zsh
    yay -S jdtls
    ```
  3. Register and enable with nvim-dap:
  ```lua
    vim.lsp.config['jdtls'] = {
      cmd = {
        'jdtls',
        '--java-executable',
        '/usr/lib/jvm/java-21-openjdk/bin/java',
      },
      filetypes = { 'java' },
      init_options = {
        bundles = bundles,
      },
    }
    vim.lsp.enable('java')
    ```

  3. Install java-debug (debug adaper):
    ```zsh
    git clone --depth=1 https://github.com/microsoft/java-debug.git
    ./mvnw clean install
    ```

  4. nvim-jdtls registers an adapter with nvim-dap named java, add a lanuch config:
  ```lua
    dap.configurations.java = {
      {
        name = 'Launch Main',
        type = 'java',
        request = 'launch',
        mainClass = function () return vim.fn.input 'Main class > ' end,
        projectName = function () return vim.fn.fnamemodify(vim.fn.getcwd(), ':p:h:t') end,
      },
    }
    ```
  5. Install `jars` which are needed to debug test classes:
  ```zsh
    git clone --depth=1 git clone --depth=1 https://github.com/microsoft/vscode-java-test.git
    cd vscode-java-test
    npm install
    npm run build-plugin
  ```

   6. Add the following before the lsp setup:
   ```lua
    local bundles = {
      vim.fn.glob(
        '/home/nerdninja420/.local/opt/java-debug/com.microsoft.java.debug.plugin/target/com.microsoft.java.debug.plugin-*.jar',
        true
      ),
    }


    local java_test_bundles = vim.split(vim.fn.glob("/home/nerdninja420/.local/opt/vscode-java-test/server/*.jar", true), "\n")
    local excluded = {
      "com.microsoft.java.test.runner-jar-with-dependencies.jar",
      "jacocoagent.jar",
    }
    for _, java_test_jar in ipairs(java_test_bundles) do
      local fname = vim.fn.fnamemodify(java_test_jar, ":t")
      if not vim.tbl_contains(excluded, fname) then
        table.insert(bundles, java_test_jar)
      end
    end


    ```


