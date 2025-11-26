import withModal from "../../../../components/hoc/modal/withModal";

class LanguageSelector extends React.Component {

    constructor(props) {
        super(props);
        this.state = { 
            searchText:""
         };
    }

    onSearchTextChange(e){
        this.setState({
            searchText:e.target.value
        })
    }

    renderLanguageList(){
        let languages = this.props.languages;
        let searchText = this.state.searchText.toLowerCase();
        return(
            languages.filter(language=>(language.lang+" "+language.display).toLowerCase().includes(searchText)).map(({lang,display},index)=>{
                let isSelected = this.props.selectedLanguages.includes(lang);
                return (
                <div key={lang+"-"+index} className={"grid"+(isSelected?" selected":"")} onClick={()=>this.props.onLanguageSelect(lang)}>
                    <SkilltronUI.util.Checkbox checked={isSelected}/>
                    <p>{display}</p>
                </div>);
            })
        )
    }

    render(){
        return(
            <div className="modal-body">
                <div className="search-container">
                    <AppIcon iconCls="icon-search" />
                    <input type="text" className="search-input" placeholder={S.getLocaleText("common.search")} 
                        value={this.state.searchText}
                        onChange={this.onSearchTextChange.bind(this)}/>
                </div>
                <div className="scroll-container">
                    <Scrollbars>
                        <div className="grid-container">
                            {this.renderLanguageList()}
                        </div>
                    </Scrollbars>
                </div>
            </div>);
    }
}

LanguageSelector.propTypes = {
    modalTitle: React.PropTypes.string,
    onOkButtonClick: React.PropTypes.func,
    onCloseButtonClick: React.PropTypes.func,
    renderAdditionalButtons: React.PropTypes.func,
    okButtonLabel: React.PropTypes.string,
    closeButtonLabel: React.PropTypes.string,
    hideDefaultButtons: React.PropTypes.bool,
    languages : React.PropTypes.array,
    header: React.PropTypes.func,
}
LanguageSelector.defaultProps = {
    modalTitle: "",
    alertMessage:null,
    onOkButtonClick: () => {},
    onCloseButtonClick: () => {},
    renderAdditionalButtons: () => {},
    okButtonLabel: "",
    hideDefaultButtons: false,
    closeButtonLabel: "",
    languages:[],
    header: () => {}
}

export default withModal(LanguageSelector, "progress-popup-ctr language-selection-modal");