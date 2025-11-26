import React from 'react';
class SearchForm extends React.Component{

    constructor(props) {
        super(props);
        this.state = {
            searchText: '',
            previousSearchText: ''
        }
    }

    clearSearch =()=>{
        const {triggerSearch} = this.props;

        this.setState({
            searchText: '',
            previousSearchText: ''
        },()=>triggerSearch(''))
    }

    setSearchText =(searchText)=>{
        this.setState({
            searchText: searchText
        })
    }

    handleSubmit =(e)=>{
        const {triggerSearch} = this.props;
        const {searchText,previousSearchText} = this.state;
        e.preventDefault();

        if(previousSearchText.trim() !== searchText.trim())
        {
            this.setState({
                previousSearchText: searchText  
            },()=>triggerSearch(searchText))   
        }
    }

    render(){
        const {
            ctrCls,
            searchIconCls,
            clearIconCls,
            isNewSearchIcon,
            isNewClearIcon,
            searchPlaceholderLanguageKey } = this.props;
        const {searchText} = this.state;
        let renderClearIcon = "";
        if (searchText) {
            renderClearIcon = (
                <div className={"clear-search"} onClick={()=>this.clearSearch()}>
                    <AppIcon isNewIcon={isNewClearIcon} iconCls={clearIconCls}/>
                </div>
            );
        }
        return (
            <div className={"search-container-ctr " + ctrCls}>
                <form onSubmit={(e)=>this.handleSubmit(e)} className={"search-form"}>
                    <div className={"search-container"}>
                        <AppIcon ctrCls="search-icon" iconCls={searchIconCls} isNewIcon={isNewSearchIcon}/>
                        <input
                            type="text"
                            placeholder={S.getLocaleText(searchPlaceholderLanguageKey)}
                            className={"search-input"}
                            onChange={(e)=>this.setSearchText(e.target.value)}
                            value={searchText}
                        />
                        {renderClearIcon}
                    </div>
                </form>
            </div>
        );
    }
}

SearchForm.propTypes={
    ctrCls: React.PropTypes.string,
    triggerSearch: React.PropTypes.func.isRequired,
    searchPlaceholderLanguageKey: React.PropTypes.string,
    searchIconCls: React.PropTypes.string,
    clearIconCls: React.PropTypes.string,
    isNewSearchIcon: React.PropTypes.bool,
    isNewClearIcon: React.PropTypes.bool
}

SearchForm.defaultProps={
    ctrCls: '',
    searchPlaceholderLanguageKey: "personalisedSkillsView.searchPlaceholderText",
    searchIconCls: 'learner-search-icon',
    clearIconCls: 'corp-close-icon',
    isNewSearchIcon: false,
    isNewClearIcon: true
}

export default SearchForm