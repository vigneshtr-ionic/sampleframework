Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.AutoSuggestSelector = React.createClass({

    propTypes: {
        serviceUrl: React.PropTypes.string.isRequired,
        queryParams: React.PropTypes.object,
        postParams:React.PropTypes.object,
        optionRenderer: React.PropTypes.func,
        keyToRender: React.PropTypes.string,
        uniqueKeyIdentifier: React.PropTypes.string,
        onSelect: React.PropTypes.func,
        onSearch: React.PropTypes.func,
        searchPlaceHolderMsg: React.PropTypes.string,
        responseKey: React.PropTypes.string,
        optionValueRenderer: React.PropTypes.func,
        isSearchButtonRequired: React.PropTypes.bool,
        showCheckBoxToSelect: React.PropTypes.bool,
        ctrCls: React.PropTypes.string,
        selectedOptions: React.PropTypes.array
    },

    getDefaultProps: function () {
        return {
            queryParams:{},
            postParams:{},
            optionRenderer: null,
            keyToRender: "displayText",
            uniqueKeyIdentifier: "id",
            requestType:"GET",
            onSelect: Utils.emptyFn,
            onSearch: Utils.emptyFn,
            optionValueRenderer: null,
            responseKey: null,
            searchPlaceHolderMsg: "",
            isSearchButtonRequired: true,
            showCheckBoxToSelect: false,
            selectedOptions:[]
        }
    },

    getInitialState: function () {
        return {
            searchText: "",
            options: [],
            preivousSearchValue: "",
            selectedOptions: this.props.selectedOptions.map(option=>Object.assign({},option)),
            isButtonDisabled: true,
            isInputFocussed: false
        };
    },

    componentDidMount: function () {
        this.searchedList = {} //Already searched key and its results goes here

        this.shortTimer  = null; //This timer is triggered when there is a delay while user types (Delay of 700ms)
        this.globalTimer = null; //This timer is triggered when the user types fast and the short timer was not triggered. (Delay of 1000ms)
    },

    componentWillReceiveProps: function (nextProps) {
        if (JSON.stringify(this.props.queryParams) !== JSON.stringify(nextProps.queryParams))
        {
            this.checkAndUpdateOptions()
        }
        if(this.props.selectedOptions!==nextProps.selectedOptions){
            this.setState({
                selectedOptions:nextProps.selectedOptions.map(option=>Object.assign({},option)),
                searchText:""
            });
        }
    },

    componentWillUnmount: function () {
        this.searchedList = {}
        this.clearBouncingTimer();
    },

    render: function () {
      var toRender = "";
      var me = this;
      var optionRenderer = this.getOptionRenderer();

      var optionsToRender = [];
      var selectedOptionsToRender = [];
        this.state.options.forEach(function (option) {
            var value = this.state.selectedOptions.find(function (item) {
                return item[me.props.uniqueKeyIdentifier] === option[me.props.uniqueKeyIdentifier]
            })
            if(value)
            {
                selectedOptionsToRender.push(optionRenderer(option,true))
            } else {
                optionsToRender.push(optionRenderer(option,false))
            }
        },this);

        this.state.selectedOptions.forEach(function (option) {
            var value = me.state.options.find(function (item) {
                return item[me.props.uniqueKeyIdentifier] === option[me.props.uniqueKeyIdentifier]
            });
            if(!value)
            {
                selectedOptionsToRender.push(optionRenderer(option,true))
            }
        });
          toRender =    <div className={"auto-suggest-select-ctr {0}".format(this.props.ctrCls)} onBlur={this.clearSearch}>
                            <div className={"auto-suggest-input"}>
                                <input type="text" name="dataInput" className={"{0}".format(this.state.selectedOptions.length > 0 ? "cropped-text" : "")}
                                       placeholder={this.props.searchPlaceHolderMsg || S.getLocaleText("common.searchHere") }
                                       autoComplete={"off"}
                                       onChange={this.textUpdate}
                                       onFocus={this.startTimerOnFocus}
                                       onBlur={this.clearBouncingTimer}
                                       value={this.state.searchText}
                                       disabled={this.props.isDisabled} />
                                {((this.state.selectedOptions.length > 0) && (!this.props.showCheckBoxToSelect)) ?
                                <div className={"selected-msg-ctr"}>
                                    <span className={""}>{"{0} selected".format(this.state.selectedOptions.length)}</span>
                                    <span className={"cross-btn"} onClick={this.searchSelection.bind(null,[])}>+</span>
                                </div> : ""}
                                { this.props.isSearchButtonRequired ? <div className={"search-button"} >
                                    <AppButton buttonCls={"search-icon search-icon-alone"}
                                               disabled={this.state.selectedOptions.length===0 || this.state.isButtonDisabled}
                                               buttonLabel={S.getLocaleText("common.search")} clickHandler={this.searchSelection.bind(null,this.state.selectedOptions)}/>
                                </div> : ""}
                            </div>
                            {(this.state.options.length > 0 || this.state.selectedOptions.length > 0) && this.state.isInputFocussed ?
                            <div className={"auto-suggest-options"}>
                                <Scrollbars ref="optionScrollbar" id="option-body" >
                                    <div className={"options-container"}>
                                        {selectedOptionsToRender}
                                        {optionsToRender}
                                    </div>
                                </Scrollbars>
                            </div> : ""}
                        </div>
      return toRender;
    },

    clearSelectedOptions: function () {
        this.setState({
            selectedOptions: [],
            searchText:""
        });
    },

    getOptionRenderer: function () {
        var me = this;
        if(this.props.optionRenderer)
        {
            return this.props.optionRenderer;
        } else {
           return  function (data,isSelected) {
               return (<div className={"auto-suggest-option"} onMouseDown={me.selectDeselectOption.bind(this, data, isSelected)}>  
                    {(!me.props.showCheckBoxToSelect && isSelected)? <AppIcon iconCls={"icon-correct-filled"} /> : ""}
                    {me.props.showCheckBoxToSelect && <SkilltronUI.util.Checkbox checked={isSelected}
                       onChange={me.selectDeselectOption.bind(this, data, isSelected)} />
                    }
                            {!me.props.optionValueRenderer ?
                            <div className={"option-text"}>
                                {data[me.props.keyToRender]}
                            </div> : me.props.optionValueRenderer(data)}
                        </div>)
            }
        }
    },

    selectDeselectOption: function (data,isSelected,e) {
        e.preventDefault();
        if (e.button === 0) {
            var me = this;
            var selectedOptions = this.state.selectedOptions;
            if (isSelected) {
                var option = selectedOptions.findAndRemove(function (item) {
                    return item[me.props.uniqueKeyIdentifier] === data[me.props.uniqueKeyIdentifier]
                }, this)
            } else {
                selectedOptions.push(data)
            }

            this.setState({
                selectedOptions: selectedOptions,
                isButtonDisabled: false
            },function () {
                if(!this.props.isSearchButtonRequired)
                {
                    this.searchSelection(this.state.selectedOptions);
                }
                this.props.onSelect(this.state.selectedOptions);
            })
        }
    },

    textUpdate: function (e) {
        var me = this;
        var searchText = e.target.value;
        var options = this.state.options;
        if(searchText.trim().length < 3)
        {
            options = [];
        }
        this.setState({
            searchText: searchText,
            options: options
        },function () {
          if(me.isSearchTextValid())
          {
             clearTimeout(me.shortTimer);
              me.shortTimer = setTimeout(function(){me.checkAndUpdateOptions()}, 700);
              if(!me.globalTimer) {
                  me.globalTimer = setTimeout(function () {
                      me.checkAndUpdateOptions()
                  }, 1000);
              }
          }
        });

    },

    checkAndUpdateOptions: function () {
        this.clearBouncingTimer();
        if(this.state.preivousSearchValue != this.state.searchText)
        {
            this.checkValidityAndTriggerSearch();
            this.globalTimer = setTimeout(this.checkAndUpdateOptions, 1000);
            this.setState({
                preivousSearchValue: this.state.searchText
            })
        }
    },

    startTimerOnFocus: function () {
        var me = this;
        this.setState({
            isInputFocussed:true
        })
        if(this.isSearchTextValid()) {
            this.checkValidityAndTriggerSearch();
            this.globalTimer = setTimeout(function () {
                me.checkAndUpdateOptions()
            }, 1000);
        }
    },

    clearSearch: function () {
        this.setState({
            options: [],
            isInputFocussed: false
        },this.clearBouncingTimer)
    },

    clearBouncingTimer: function () {
        clearTimeout(this.shortTimer);
        clearTimeout(this.globalTimer);
    },

    getData: function () {
        if(!this.checkIfAlreadySearched()) {
            var me = this;
            var url = this.props.serviceUrl;
            if(this.props.requestType !== "POST") {
                var param = this.props.queryParams;
                param.searchText = this.state.searchText;
                url = this.bindParametersWithUrl(this.props.serviceUrl,param)
            }

            var getAutoSuggestResults = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl(url),
                callType: Heuristix.AjaxCaller.MethodTypes[this.props.requestType],
                callback: function (responseText) {
                    if(me.props.responseKey) {
                        var searchResults = JSON.parse(responseText);
                        var options = searchResults[me.props.responseKey];
                        me.searchedList[me.state.searchText] = options
                        me.setState({
                            options: options
                        })
                    } else {
                        var searchResults = JSON.parse(responseText);
                        me.searchedList[me.state.searchText] = searchResults
                        me.setState({
                            options: searchResults
                        })
                    }
                }
            });

            if(this.props.requestType === "POST") {
                var param = this.props.postParams;
                param.searchText = this.state.searchText;
                getAutoSuggestResults.parameterString = JSON.stringify(param);
            }

            getAutoSuggestResults.submitRequest();
        } else {
            this.setState({
                options: this.searchedList[this.state.searchText]
            })
        }
    },

    searchSelection: function (selectedOptions) {
        var me = this;
      this.setState({
          selectedOptions:selectedOptions,
          isButtonDisabled: true
      },function(){
          me.props.onSearch(me.state.selectedOptions);
      });
    },

    checkIfAlreadySearched: function () {
        return this.state.searchText in this.searchedList;
    },

    checkValidityAndTriggerSearch: function () {
          if(this.isSearchTextValid())
          {
              this.getData();
          } else {
              this.setState({
                  options: []
              })
          }
    },

    isSearchTextValid: function () { //Search is triggered only for more than  3 characters
        return this.state.searchText.trim().length >= 3
    },

    bindParametersWithUrl: function (url, param) {
        var keys = Object.keys(param);
        keys.forEach(function (item, index) {
            if (index === 0) {
                url = url + "?{0}={1}".format(item, param[item])
            } else {
                url = url + "&{0}={1}".format(item, param[item])
            }
        });
        return url;
    },

});
