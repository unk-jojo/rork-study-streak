import SwiftUI
import Charts

struct BrightspaceView: View {
    @State private var viewModel = BrightspaceViewModel()
    @State private var showCourseDetail: BSMyEnrollment?
    @State private var showSuggestions: Bool = false
    @State private var urlValidationState: URLValidation = .empty
    @State private var showGPASheet: Bool = false
    @State private var animateDashboard: Bool = false
    @State private var submissionTarget: (orgUnitId: Int, folder: BSDropboxFolder, courseName: String)?
    @State private var showBSSubmissionSheet: Bool = false
    @State private var clipboardURL: String?
    @State private var showSchoolPicker: Bool = false
    @State private var isURLFieldFocused: Bool = false
    @State private var heroAnimated: Bool = false

    private enum URLValidation {
        case empty, typing, valid, invalid
    }

    private let commonInstitutions: [(name: String, url: String, region: String)] = [
        // Ontario Colleges
        ("Conestoga College", "conestoga.brightspace.com", "Ontario"),
        ("Algonquin College", "algonquincollege.brightspace.com", "Ontario"),
        ("Humber College", "humber.brightspace.com", "Ontario"),
        ("Seneca Polytechnic", "senecacollege.brightspace.com", "Ontario"),
        ("George Brown College", "georgebrown.brightspace.com", "Ontario"),
        ("Sheridan College", "sheridan.brightspace.com", "Ontario"),
        ("Mohawk College", "mohawk.brightspace.com", "Ontario"),
        ("Fanshawe College", "fanshawec.brightspace.com", "Ontario"),
        ("Durham College", "durhamcollege.brightspace.com", "Ontario"),
        ("Centennial College", "centennialcollege.brightspace.com", "Ontario"),
        ("Niagara College", "niagaracollege.brightspace.com", "Ontario"),
        ("Lambton College", "lambton.brightspace.com", "Ontario"),
        ("Georgian College", "georgian.brightspace.com", "Ontario"),
        ("St. Clair College", "stclaircollege.brightspace.com", "Ontario"),
        ("Fleming College", "flemingcollege.brightspace.com", "Ontario"),
        ("Cambrian College", "cambriancollege.brightspace.com", "Ontario"),
        ("Loyalist College", "loyalistcollege.brightspace.com", "Ontario"),
        ("Canadore College", "canadore.brightspace.com", "Ontario"),
        ("St. Lawrence College", "stlawrencecollege.brightspace.com", "Ontario"),
        ("Confederation College", "confederationcollege.brightspace.com", "Ontario"),
        ("Northern College", "northerncollege.brightspace.com", "Ontario"),
        ("La Cité College", "lacitec.brightspace.com", "Ontario"),
        ("Boréal College", "boreal.brightspace.com", "Ontario"),
        ("Sault College", "saultcollege.brightspace.com", "Ontario"),
        ("Collège Boréal", "collegeboreal.brightspace.com", "Ontario"),
        // Ontario Universities
        ("University of Waterloo", "learn.uwaterloo.ca", "Ontario"),
        ("Brock University", "lms.brocku.ca", "Ontario"),
        ("Wilfrid Laurier University", "mylearningspace.wlu.ca", "Ontario"),
        ("Western University", "owl.uwo.ca", "Ontario"),
        ("McMaster University", "avenue.mcmaster.ca", "Ontario"),
        ("University of Guelph", "courselink.uoguelph.ca", "Ontario"),
        ("University of Toronto", "q.utoronto.ca", "Ontario"),
        ("Toronto Metropolitan University", "courses.torontomu.ca", "Ontario"),
        ("Carleton University", "brightspace.carleton.ca", "Ontario"),
        ("University of Ottawa", "uottawa.brightspace.com", "Ontario"),
        ("Ontario Tech University", "learn.ontariotechu.ca", "Ontario"),
        ("Trent University", "trentu.brightspace.com", "Ontario"),
        ("Lakehead University", "lakehead.brightspace.com", "Ontario"),
        ("Nipissing University", "nipissingu.brightspace.com", "Ontario"),
        ("Laurentian University", "lms.laurentian.ca", "Ontario"),
        ("Algoma University", "lms.algomau.ca", "Ontario"),
        ("York University", "eclass.yorku.ca", "Ontario"),
        ("Queen's University", "queensu.brightspace.com", "Ontario"),
        ("University of Windsor", "uwindsor.brightspace.com", "Ontario"),
        // Quebec
        ("Concordia University", "moodle.concordia.ca", "Quebec"),
        ("Dawson College", "dawsoncollege.brightspace.com", "Quebec"),
        ("Vanier College", "vaniercollege.brightspace.com", "Quebec"),
        ("John Abbott College", "johnabbott.brightspace.com", "Quebec"),
        ("McGill University", "mycourses.mcgill.ca", "Quebec"),
        ("Champlain College", "champlaincollege.brightspace.com", "Quebec"),
        ("Heritage College", "heritagecollege.brightspace.com", "Quebec"),
        ("Marianopolis College", "marianopolis.brightspace.com", "Quebec"),
        // Atlantic Canada
        ("Dalhousie University", "dal.brightspace.com", "Atlantic"),
        ("Holland College", "hollandcollege.brightspace.com", "Atlantic"),
        ("University of New Brunswick", "lms.unb.ca", "Atlantic"),
        ("Mount Allison University", "mta.brightspace.com", "Atlantic"),
        ("St. Thomas University", "stu.brightspace.com", "Atlantic"),
        ("Cape Breton University", "cbu.brightspace.com", "Atlantic"),
        ("NSCC", "nscc.brightspace.com", "Atlantic"),
        ("NBCC", "nbcc.brightspace.com", "Atlantic"),
        ("Memorial University", "online.mun.ca", "Atlantic"),
        ("College of the North Atlantic", "cna.brightspace.com", "Atlantic"),
        ("UPEI", "upei.brightspace.com", "Atlantic"),
        ("Acadia University", "acadia.brightspace.com", "Atlantic"),
        ("St. Francis Xavier University", "stfx.brightspace.com", "Atlantic"),
        ("Mount Saint Vincent University", "msvu.brightspace.com", "Atlantic"),
        // Western Canada
        ("University of Alberta", "eclass.srv.ualberta.ca", "Western Canada"),
        ("University of Calgary", "d2l.ucalgary.ca", "Western Canada"),
        ("University of Manitoba", "universityofmanitoba.desire2learn.com", "Western Canada"),
        ("BCIT", "learn.bcit.ca", "Western Canada"),
        ("Capilano University", "capilanou.brightspace.com", "Western Canada"),
        ("Red River College", "redrivercollege.brightspace.com", "Western Canada"),
        ("SAIT", "sait.brightspace.com", "Western Canada"),
        ("NAIT", "nait.brightspace.com", "Western Canada"),
        ("University of Saskatchewan", "learn.usask.ca", "Western Canada"),
        ("University of Regina", "uregina.brightspace.com", "Western Canada"),
        ("Saskatchewan Polytechnic", "saskpolytech.brightspace.com", "Western Canada"),
        ("University of the Fraser Valley", "ufv.brightspace.com", "Western Canada"),
        ("Thompson Rivers University", "tru.brightspace.com", "Western Canada"),
        ("Douglas College", "douglas.brightspace.com", "Western Canada"),
        ("Langara College", "langara.brightspace.com", "Western Canada"),
        ("Kwantlen Polytechnic University", "kpu.brightspace.com", "Western Canada"),
        ("Okanagan College", "okanagan.brightspace.com", "Western Canada"),
        ("Camosun College", "camosun.brightspace.com", "Western Canada"),
        ("Selkirk College", "selkirk.brightspace.com", "Western Canada"),
        ("Vancouver Island University", "viu.brightspace.com", "Western Canada"),
        ("University of Lethbridge", "uleth.brightspace.com", "Western Canada"),
        ("Bow Valley College", "bowvalleycollege.brightspace.com", "Western Canada"),
        ("NorQuest College", "norquest.brightspace.com", "Western Canada"),
        ("MacEwan University", "macewan.brightspace.com", "Western Canada"),
        ("Mount Royal University", "mru.brightspace.com", "Western Canada"),
        ("Assiniboine Community College", "assiniboine.brightspace.com", "Western Canada"),
        ("University College of the North", "ucn.brightspace.com", "Western Canada"),
        ("Athabasca University", "athabasca.brightspace.com", "Western Canada"),
        ("University of Northern British Columbia", "unbc.brightspace.com", "Western Canada"),
        ("College of the Rockies", "cotr.brightspace.com", "Western Canada"),
        ("North Island College", "nic.brightspace.com", "Western Canada"),
        ("Olds College", "oldscollege.brightspace.com", "Western Canada"),
        ("Lethbridge College", "lethbridgecollege.brightspace.com", "Western Canada"),
        ("Medicine Hat College", "mhc.brightspace.com", "Western Canada"),
        ("Lakeland College", "lakelandcollege.brightspace.com", "Western Canada"),
        ("Grande Prairie Regional College", "gprc.brightspace.com", "Western Canada"),
        ("Keyano College", "keyano.brightspace.com", "Western Canada"),
        ("Portage College", "portagecollege.brightspace.com", "Western Canada"),
        ("Brandon University", "brandonu.brightspace.com", "Western Canada"),
        ("University of Winnipeg", "uwinnipeg.brightspace.com", "Western Canada"),
        // US — Major Universities
        ("Purdue University", "purdue.brightspace.com", "US Universities"),
        ("Arizona State University", "myasucourses.asu.edu", "US Universities"),
        ("University of Minnesota", "umn.brightspace.com", "US Universities"),
        ("Brigham Young University", "byu.brightspace.com", "US Universities"),
        ("University of South Florida", "usf.brightspace.com", "US Universities"),
        ("University of Wisconsin-Madison", "uwmadison.brightspace.com", "US Universities"),
        ("University of Hawaii", "laulima.hawaii.edu", "US Universities"),
        ("Augusta University", "lms.augusta.edu", "US Universities"),
        ("Valdosta State University", "blazeview.valdosta.edu", "US Universities"),
        ("Southern New Hampshire University", "snhu.brightspace.com", "US Universities"),
        ("Indiana University", "iu.brightspace.com", "US Universities"),
        ("University of Central Florida", "webcourses.ucf.edu", "US Universities"),
        ("Colorado State University", "colostate.brightspace.com", "US Universities"),
        ("Oregon State University", "oregonstate.brightspace.com", "US Universities"),
        ("University of North Dakota", "und.brightspace.com", "US Universities"),
        ("Georgia State University", "gsu.brightspace.com", "US Universities"),
        ("Western Michigan University", "wmich.brightspace.com", "US Universities"),
        ("University of Vermont", "uvm.brightspace.com", "US Universities"),
        ("University of Northern Iowa", "uni.brightspace.com", "US Universities"),
        ("University of Memphis", "memphis.brightspace.com", "US Universities"),
        ("University of Scranton", "scranton.brightspace.com", "US Universities"),
        ("Regis University", "regis.brightspace.com", "US Universities"),
        ("Kennesaw State University", "kennesaw.brightspace.com", "US Universities"),
        ("Ball State University", "bsu.brightspace.com", "US Universities"),
        ("Indiana State University", "indstate.brightspace.com", "US Universities"),
        // US — Additional Major Universities
        ("University of Florida", "elearning.ufl.edu", "US Universities"),
        ("Penn State University", "psu.brightspace.com", "US Universities"),
        ("University of Michigan", "umich.brightspace.com", "US Universities"),
        ("Ohio State University", "osu.brightspace.com", "US Universities"),
        ("Texas A&M University", "tamu.brightspace.com", "US Universities"),
        ("University of Georgia", "uga.brightspace.com", "US Universities"),
        ("University of Illinois", "uiuc.brightspace.com", "US Universities"),
        ("University of Iowa", "uiowa.brightspace.com", "US Universities"),
        ("Michigan State University", "msu.brightspace.com", "US Universities"),
        ("University of Kentucky", "uky.brightspace.com", "US Universities"),
        ("University of Alabama", "ua.brightspace.com", "US Universities"),
        ("University of Tennessee", "utk.brightspace.com", "US Universities"),
        ("University of South Carolina", "usc.brightspace.com", "US Universities"),
        ("University of Arkansas", "uark.brightspace.com", "US Universities"),
        ("University of Mississippi", "olemiss.brightspace.com", "US Universities"),
        ("Louisiana State University", "lsu.brightspace.com", "US Universities"),
        ("University of Nebraska", "unl.brightspace.com", "US Universities"),
        ("University of Kansas", "ku.brightspace.com", "US Universities"),
        ("University of Oklahoma", "ou.brightspace.com", "US Universities"),
        ("Oklahoma State University", "okstate.brightspace.com", "US Universities"),
        ("University of Missouri", "mizzou.brightspace.com", "US Universities"),
        ("Kansas State University", "ksu.brightspace.com", "US Universities"),
        ("Iowa State University", "iastate.brightspace.com", "US Universities"),
        ("West Virginia University", "wvu.brightspace.com", "US Universities"),
        ("University of Connecticut", "uconn.brightspace.com", "US Universities"),
        ("University of Massachusetts Amherst", "umass.brightspace.com", "US Universities"),
        ("University of Rhode Island", "uri.brightspace.com", "US Universities"),
        ("University of New Hampshire", "unh.brightspace.com", "US Universities"),
        ("University of Maine", "umaine.brightspace.com", "US Universities"),
        ("Rutgers University", "rutgers.brightspace.com", "US Universities"),
        ("Temple University", "temple.brightspace.com", "US Universities"),
        ("Drexel University", "drexel.brightspace.com", "US Universities"),
        ("Villanova University", "villanova.brightspace.com", "US Universities"),
        ("George Mason University", "gmu.brightspace.com", "US Universities"),
        ("Virginia Tech", "vt.brightspace.com", "US Universities"),
        ("Old Dominion University", "odu.brightspace.com", "US Universities"),
        ("James Madison University", "jmu.brightspace.com", "US Universities"),
        ("Virginia Commonwealth University", "vcu.brightspace.com", "US Universities"),
        ("University of Maryland", "umd.brightspace.com", "US Universities"),
        ("Towson University", "towson.brightspace.com", "US Universities"),
        ("University of Delaware", "udel.brightspace.com", "US Universities"),
        ("University of North Carolina Charlotte", "uncc.brightspace.com", "US Universities"),
        ("North Carolina State University", "ncsu.brightspace.com", "US Universities"),
        ("East Carolina University", "ecu.brightspace.com", "US Universities"),
        ("Appalachian State University", "appstate.brightspace.com", "US Universities"),
        ("Clemson University", "clemson.brightspace.com", "US Universities"),
        ("College of Charleston", "cofc.brightspace.com", "US Universities"),
        ("University of Louisville", "louisville.brightspace.com", "US Universities"),
        ("Northern Kentucky University", "nku.brightspace.com", "US Universities"),
        ("Murray State University", "murraystate.brightspace.com", "US Universities"),
        ("Middle Tennessee State University", "mtsu.brightspace.com", "US Universities"),
        ("East Tennessee State University", "etsu.brightspace.com", "US Universities"),
        ("University of Alabama Birmingham", "uab.brightspace.com", "US Universities"),
        ("Auburn University", "auburn.brightspace.com", "US Universities"),
        ("Troy University", "troy.brightspace.com", "US Universities"),
        ("University of South Alabama", "southalabama.brightspace.com", "US Universities"),
        ("Jacksonville State University", "jsu.brightspace.com", "US Universities"),
        ("Florida State University", "fsu.brightspace.com", "US Universities"),
        ("Florida International University", "fiu.brightspace.com", "US Universities"),
        ("Florida Atlantic University", "fau.brightspace.com", "US Universities"),
        ("University of North Florida", "unf.brightspace.com", "US Universities"),
        ("Florida Gulf Coast University", "fgcu.brightspace.com", "US Universities"),
        ("University of West Florida", "uwf.brightspace.com", "US Universities"),
        ("University of Texas San Antonio", "utsa.brightspace.com", "US Universities"),
        ("University of Texas Arlington", "uta.brightspace.com", "US Universities"),
        ("University of Texas El Paso", "utep.brightspace.com", "US Universities"),
        ("University of North Texas", "unt.brightspace.com", "US Universities"),
        ("Texas State University", "txstate.brightspace.com", "US Universities"),
        ("Sam Houston State University", "shsu.brightspace.com", "US Universities"),
        ("Stephen F. Austin State University", "sfasu.brightspace.com", "US Universities"),
        ("Texas Tech University", "ttu.brightspace.com", "US Universities"),
        ("University of Houston", "uh.brightspace.com", "US Universities"),
        ("Lamar University", "lamar.brightspace.com", "US Universities"),
        ("Wichita State University", "wichita.brightspace.com", "US Universities"),
        ("Emporia State University", "emporia.brightspace.com", "US Universities"),
        ("University of Central Oklahoma", "uco.brightspace.com", "US Universities"),
        ("Northeastern State University", "nsuok.brightspace.com", "US Universities"),
        ("University of Tulsa", "utulsa.brightspace.com", "US Universities"),
        ("University of Central Arkansas", "uca.brightspace.com", "US Universities"),
        ("Arkansas State University", "astate.brightspace.com", "US Universities"),
        ("University of Louisiana Lafayette", "louisiana.brightspace.com", "US Universities"),
        ("Louisiana Tech University", "latech.brightspace.com", "US Universities"),
        ("University of New Orleans", "uno.brightspace.com", "US Universities"),
        ("Southeastern Louisiana University", "selu.brightspace.com", "US Universities"),
        ("University of Southern Mississippi", "usm.brightspace.com", "US Universities"),
        ("Mississippi State University", "msstate.brightspace.com", "US Universities"),
        ("Jackson State University", "jsums.brightspace.com", "US Universities"),
        ("University of Colorado Denver", "ucdenver.brightspace.com", "US Universities"),
        ("Colorado School of Mines", "mines.brightspace.com", "US Universities"),
        ("University of Wyoming", "uwyo.brightspace.com", "US Universities"),
        ("New Mexico State University", "nmsu.brightspace.com", "US Universities"),
        ("University of New Mexico", "unm.brightspace.com", "US Universities"),
        ("University of Nevada Las Vegas", "unlv.brightspace.com", "US Universities"),
        ("University of Nevada Reno", "unr.brightspace.com", "US Universities"),
        ("San Diego State University", "sdsu.brightspace.com", "US Universities"),
        ("San Jose State University", "sjsu.brightspace.com", "US Universities"),
        ("California State University Fullerton", "csuf.brightspace.com", "US Universities"),
        ("California State University Long Beach", "csulb.brightspace.com", "US Universities"),
        ("California State University Northridge", "csun.brightspace.com", "US Universities"),
        ("California State University Sacramento", "csus.brightspace.com", "US Universities"),
        ("California State University Fresno", "csufresno.brightspace.com", "US Universities"),
        ("California State University San Bernardino", "csusb.brightspace.com", "US Universities"),
        ("California State Polytechnic Pomona", "cpp.brightspace.com", "US Universities"),
        ("Humboldt State University", "humboldt.brightspace.com", "US Universities"),
        ("Sonoma State University", "sonoma.brightspace.com", "US Universities"),
        ("University of Washington", "uw.brightspace.com", "US Universities"),
        ("Washington State University", "wsu.brightspace.com", "US Universities"),
        ("Western Washington University", "wwu.brightspace.com", "US Universities"),
        ("Eastern Washington University", "ewu.brightspace.com", "US Universities"),
        ("Central Washington University", "cwu.brightspace.com", "US Universities"),
        ("University of Alaska Anchorage", "uaa.brightspace.com", "US Universities"),
        ("University of Alaska Fairbanks", "uaf.brightspace.com", "US Universities"),
        // US — Historically Black Colleges & Universities (HBCUs)
        ("Howard University", "howard.brightspace.com", "US HBCUs"),
        ("Morehouse College", "morehouse.brightspace.com", "US HBCUs"),
        ("Spelman College", "spelman.brightspace.com", "US HBCUs"),
        ("Hampton University", "hampton.brightspace.com", "US HBCUs"),
        ("North Carolina A&T State University", "ncat.brightspace.com", "US HBCUs"),
        ("Florida A&M University", "famu.brightspace.com", "US HBCUs"),
        ("Tennessee State University", "tnstate.brightspace.com", "US HBCUs"),
        ("Morgan State University", "morgan.brightspace.com", "US HBCUs"),
        ("Tuskegee University", "tuskegee.brightspace.com", "US HBCUs"),
        ("Southern University", "subr.brightspace.com", "US HBCUs"),
        ("Prairie View A&M University", "pvamu.brightspace.com", "US HBCUs"),
        ("Norfolk State University", "nsu.brightspace.com", "US HBCUs"),
        ("Grambling State University", "gram.brightspace.com", "US HBCUs"),
        ("Alcorn State University", "alcorn.brightspace.com", "US HBCUs"),
        ("Delaware State University", "desu.brightspace.com", "US HBCUs"),
        ("Bowie State University", "bowiestate.brightspace.com", "US HBCUs"),
        ("Coppin State University", "coppin.brightspace.com", "US HBCUs"),
        ("Central State University", "centralstate.brightspace.com", "US HBCUs"),
        ("Alabama State University", "alasu.brightspace.com", "US HBCUs"),
        ("South Carolina State University", "scsu.brightspace.com", "US HBCUs"),
        ("Bethune-Cookman University", "cookman.brightspace.com", "US HBCUs"),
        ("Clark Atlanta University", "cau.brightspace.com", "US HBCUs"),
        ("Winston-Salem State University", "wssu.brightspace.com", "US HBCUs"),
        ("Fayetteville State University", "uncfsu.brightspace.com", "US HBCUs"),
        ("Elizabeth City State University", "ecsu.brightspace.com", "US HBCUs"),
        // US — Private Universities
        ("Liberty University", "liberty.brightspace.com", "US Private Universities"),
        ("Grand Canyon University", "gcu.brightspace.com", "US Private Universities"),
        ("Nova Southeastern University", "nova.brightspace.com", "US Private Universities"),
        ("Full Sail University", "fullsail.brightspace.com", "US Private Universities"),
        ("Embry-Riddle Aeronautical University", "erau.brightspace.com", "US Private Universities"),
        ("Seton Hall University", "shu.brightspace.com", "US Private Universities"),
        ("Quinnipiac University", "quinnipiac.brightspace.com", "US Private Universities"),
        ("Sacred Heart University", "sacredheart.brightspace.com", "US Private Universities"),
        ("Duquesne University", "duquesne.brightspace.com", "US Private Universities"),
        ("DePaul University", "depaul.brightspace.com", "US Private Universities"),
        ("Loyola University Chicago", "luc.brightspace.com", "US Private Universities"),
        ("Marquette University", "marquette.brightspace.com", "US Private Universities"),
        ("Creighton University", "creighton.brightspace.com", "US Private Universities"),
        ("Gonzaga University", "gonzaga.brightspace.com", "US Private Universities"),
        ("University of San Diego", "sandiego.brightspace.com", "US Private Universities"),
        ("University of San Francisco", "usfca.brightspace.com", "US Private Universities"),
        ("University of Portland", "up.brightspace.com", "US Private Universities"),
        ("Seattle University", "seattleu.brightspace.com", "US Private Universities"),
        ("University of Denver", "du.brightspace.com", "US Private Universities"),
        ("Bellarmine University", "bellarmine.brightspace.com", "US Private Universities"),
        ("Xavier University", "xavier.brightspace.com", "US Private Universities"),
        ("University of Dayton", "udayton.brightspace.com", "US Private Universities"),
        ("Butler University", "butler.brightspace.com", "US Private Universities"),
        ("Valparaiso University", "valpo.brightspace.com", "US Private Universities"),
        ("Drake University", "drake.brightspace.com", "US Private Universities"),
        ("Elon University", "elon.brightspace.com", "US Private Universities"),
        ("High Point University", "highpoint.brightspace.com", "US Private Universities"),
        ("Samford University", "samford.brightspace.com", "US Private Universities"),
        ("Belmont University", "belmont.brightspace.com", "US Private Universities"),
        ("Lipscomb University", "lipscomb.brightspace.com", "US Private Universities"),
        // US — Online / For-Profit Universities
        ("Western Governors University", "wgu.brightspace.com", "US Online Universities"),
        ("Purdue University Global", "purdueglobal.brightspace.com", "US Online Universities"),
        ("SNHU Online", "online.snhu.brightspace.com", "US Online Universities"),
        ("American Public University", "apus.brightspace.com", "US Online Universities"),
        ("Post University", "post.brightspace.com", "US Online Universities"),
        ("National University", "nu.brightspace.com", "US Online Universities"),
        ("Capella University", "capella.brightspace.com", "US Online Universities"),
        ("Walden University", "walden.brightspace.com", "US Online Universities"),
        ("Strayer University", "strayer.brightspace.com", "US Online Universities"),
        ("University of Wisconsin-Milwaukee", "uwm.brightspace.com", "US Universities"),
        ("University of Wisconsin-Oshkosh", "uwosh.brightspace.com", "US Universities"),
        ("University of Wisconsin-La Crosse", "uwlax.brightspace.com", "US Universities"),
        ("University of Wisconsin-Whitewater", "uww.brightspace.com", "US Universities"),
        ("University of Wisconsin-Stout", "uwstout.brightspace.com", "US Universities"),
        ("University of Wisconsin-Eau Claire", "uwec.brightspace.com", "US Universities"),
        ("University of Wisconsin-Green Bay", "uwgb.brightspace.com", "US Universities"),
        ("University of Wisconsin-Platteville", "uwplatt.brightspace.com", "US Universities"),
        ("University of Wisconsin-Stevens Point", "uwsp.brightspace.com", "US Universities"),
        ("University of Wisconsin-Parkside", "uwp.brightspace.com", "US Universities"),
        ("University of Wisconsin-River Falls", "uwrf.brightspace.com", "US Universities"),
        ("University of Wisconsin-Superior", "uwsuper.brightspace.com", "US Universities"),
        ("Georgia Southern University", "georgiasouthern.brightspace.com", "US Universities"),
        ("Georgia College & State University", "gcsu.brightspace.com", "US Universities"),
        ("Mercer University", "mercer.brightspace.com", "US Universities"),
        ("University of North Georgia", "ung.brightspace.com", "US Universities"),
        ("Columbus State University", "columbusstate.brightspace.com", "US Universities"),
        ("Fort Valley State University", "fvsu.brightspace.com", "US Universities"),
        ("Middle Georgia State University", "mga.brightspace.com", "US Universities"),
        ("Dalton State College", "daltonstate.brightspace.com", "US Universities"),
        ("University of West Georgia", "westga.brightspace.com", "US Universities"),
        ("Gordon State College", "gordonstate.brightspace.com", "US Universities"),
        ("South Georgia State College", "sgsc.brightspace.com", "US Universities"),
        ("Abraham Baldwin Agricultural College", "abac.brightspace.com", "US Universities"),
        ("Boise State University", "boisestate.brightspace.com", "US Universities"),
        ("Montana State University", "montanastate.brightspace.com", "US Universities"),
        ("University of Montana", "umt.brightspace.com", "US Universities"),
        ("Portland State University", "pdx.brightspace.com", "US Universities"),
        ("University of Oregon", "uoregon.brightspace.com", "US Universities"),
        ("Eastern Oregon University", "eou.brightspace.com", "US Universities"),
        ("Southern Oregon University", "sou.brightspace.com", "US Universities"),
        ("Western Oregon University", "wou.brightspace.com", "US Universities"),
        ("University of Idaho", "uidaho.brightspace.com", "US Universities"),
        ("Idaho State University", "isu.brightspace.com", "US Universities"),
        ("Utah State University", "usu.brightspace.com", "US Universities"),
        ("Weber State University", "weber.brightspace.com", "US Universities"),
        ("Dixie State University", "dixie.brightspace.com", "US Universities"),
        ("Utah Valley University", "uvu.brightspace.com", "US Universities"),
        ("University of Northern Colorado", "unco.brightspace.com", "US Universities"),
        // SUNY System
        ("SUNY (System-wide)", "suny.brightspace.com", "SUNY"),
        ("SUNY Albany", "sunyalbany.brightspace.com", "SUNY"),
        ("SUNY Binghamton", "binghamton.brightspace.com", "SUNY"),
        ("SUNY Buffalo", "ublearns.buffalo.edu", "SUNY"),
        ("Stony Brook University", "stonybrook.brightspace.com", "SUNY"),
        ("SUNY Oswego", "oswego.brightspace.com", "SUNY"),
        ("SUNY New Paltz", "newpaltz.brightspace.com", "SUNY"),
        ("SUNY Oneonta", "oneonta.brightspace.com", "SUNY"),
        ("SUNY Plattsburgh", "plattsburgh.brightspace.com", "SUNY"),
        ("SUNY Cortland", "cortland.brightspace.com", "SUNY"),
        ("SUNY Fredonia", "fredonia.brightspace.com", "SUNY"),
        ("SUNY Geneseo", "geneseo.brightspace.com", "SUNY"),
        ("SUNY Brockport", "brockport.brightspace.com", "SUNY"),
        ("SUNY Potsdam", "potsdam.brightspace.com", "SUNY"),
        ("SUNY Purchase", "purchase.brightspace.com", "SUNY"),
        ("SUNY Old Westbury", "oldwestbury.brightspace.com", "SUNY"),
        ("SUNY Polytechnic Institute", "sunypoly.brightspace.com", "SUNY"),
        ("SUNY Orange", "sunyorange.brightspace.com", "SUNY"),
        ("SUNY Dutchess CC", "sunydutchess.brightspace.com", "SUNY"),
        ("SUNY Adirondack", "sunyadk.brightspace.com", "SUNY"),
        ("SUNY Sullivan", "sunysullivan.brightspace.com", "SUNY"),
        ("SUNY Westchester CC", "sunywcc.brightspace.com", "SUNY"),
        ("SUNY Rockland CC", "sunyrockland.brightspace.com", "SUNY"),
        ("SUNY Broome", "sunybroome.brightspace.com", "SUNY"),
        ("SUNY Erie CC", "sunyerie.brightspace.com", "SUNY"),
        ("SUNY Niagara CC", "sunyniagara.brightspace.com", "SUNY"),
        ("SUNY Monroe CC", "sunymonroe.brightspace.com", "SUNY"),
        ("SUNY Onondaga CC", "sunyocc.brightspace.com", "SUNY"),
        ("SUNY Mohawk Valley CC", "sunymvcc.brightspace.com", "SUNY"),
        ("SUNY Corning CC", "sunycorning.brightspace.com", "SUNY"),
        ("SUNY Finger Lakes CC", "sunyflcc.brightspace.com", "SUNY"),
        ("Hudson Valley CC", "hvcc.brightspace.com", "SUNY"),
        ("SUNY Buffalo State", "buffalostate.brightspace.com", "SUNY"),
        ("SUNY Farmingdale State", "farmingdale.brightspace.com", "SUNY"),
        ("SUNY Empire State University", "sunyempire.brightspace.com", "SUNY"),
        ("SUNY ESF", "esf.brightspace.com", "SUNY"),
        ("SUNY Maritime College", "sunymaritime.brightspace.com", "SUNY"),
        ("SUNY Morrisville", "morrisville.brightspace.com", "SUNY"),
        ("SUNY Canton", "canton.brightspace.com", "SUNY"),
        ("SUNY Cobleskill", "cobleskill.brightspace.com", "SUNY"),
        ("SUNY Delhi", "delhi.brightspace.com", "SUNY"),
        ("Fashion Institute of Technology (SUNY)", "fitnyc.brightspace.com", "SUNY"),
        ("SUNY Downstate Health Sciences", "downstate.brightspace.com", "SUNY"),
        ("SUNY Upstate Medical University", "upstate.brightspace.com", "SUNY"),
        ("SUNY Optometry", "sunyopt.brightspace.com", "SUNY"),
        ("SUNY Schenectady CC", "sunysccc.brightspace.com", "SUNY"),
        ("SUNY Fulton-Montgomery CC", "fmcc.brightspace.com", "SUNY"),
        ("SUNY Herkimer College", "herkimer.brightspace.com", "SUNY"),
        ("SUNY Jefferson CC", "sunyjefferson.brightspace.com", "SUNY"),
        ("SUNY North Country CC", "nccc.brightspace.com", "SUNY"),
        ("SUNY Tompkins Cortland CC", "tc3.brightspace.com", "SUNY"),
        ("SUNY Ulster CC", "sunyulster.brightspace.com", "SUNY"),
        ("SUNY Columbia-Greene CC", "sunycgcc.brightspace.com", "SUNY"),
        ("SUNY Clinton CC", "clintoncc.brightspace.com", "SUNY"),
        ("SUNY Cayuga CC", "cayuga.brightspace.com", "SUNY"),
        ("SUNY Genesee CC", "genesee.brightspace.com", "SUNY"),
        ("SUNY Jamestown CC", "sunyjcc.brightspace.com", "SUNY"),
        ("Suffolk County CC (SUNY)", "sunysuffolk.brightspace.com", "SUNY"),
        ("SUNY Nassau CC", "ncc.brightspace.com", "SUNY"),
        // CUNY System
        ("CUNY (System-wide)", "brightspace.cuny.edu", "CUNY"),
        ("CUNY Baruch College", "baruch.brightspace.cuny.edu", "CUNY"),
        ("CUNY Brooklyn College", "brooklyn.brightspace.cuny.edu", "CUNY"),
        ("CUNY City College", "ccny.brightspace.cuny.edu", "CUNY"),
        ("CUNY Hunter College", "hunter.brightspace.cuny.edu", "CUNY"),
        ("CUNY Queens College", "queens.brightspace.cuny.edu", "CUNY"),
        ("CUNY Lehman College", "lehman.brightspace.cuny.edu", "CUNY"),
        ("CUNY John Jay College", "johnjay.brightspace.cuny.edu", "CUNY"),
        ("CUNY College of Staten Island", "csi.brightspace.cuny.edu", "CUNY"),
        ("CUNY York College", "york.brightspace.cuny.edu", "CUNY"),
        ("CUNY Medgar Evers College", "mec.brightspace.cuny.edu", "CUNY"),
        ("CUNY New York City College of Technology", "citytech.brightspace.cuny.edu", "CUNY"),
        ("CUNY Hostos CC", "hostos.brightspace.cuny.edu", "CUNY"),
        ("CUNY LaGuardia CC", "laguardia.brightspace.cuny.edu", "CUNY"),
        ("CUNY Queensborough CC", "qcc.brightspace.cuny.edu", "CUNY"),
        ("CUNY Bronx CC", "bcc.brightspace.cuny.edu", "CUNY"),
        ("CUNY Kingsborough CC", "kbcc.brightspace.cuny.edu", "CUNY"),
        ("CUNY Borough of Manhattan CC", "bmcc.brightspace.cuny.edu", "CUNY"),
        ("CUNY Guttman CC", "guttman.brightspace.cuny.edu", "CUNY"),
        ("CUNY Graduate Center", "gc.brightspace.cuny.edu", "CUNY"),
        ("CUNY School of Professional Studies", "sps.brightspace.cuny.edu", "CUNY"),
        ("CUNY School of Law", "law.brightspace.cuny.edu", "CUNY"),
        ("CUNY School of Labor & Urban Studies", "slus.brightspace.cuny.edu", "CUNY"),
        ("CUNY Craig Newmark Journalism School", "journalism.brightspace.cuny.edu", "CUNY"),
        ("CUNY School of Public Health", "sph.brightspace.cuny.edu", "CUNY"),
        // US — Community Colleges
        ("Hennepin Technical College", "hennepintech.brightspace.com", "US Community Colleges"),
        ("Minneapolis College", "minneapolis.brightspace.com", "US Community Colleges"),
        ("Sinclair Community College", "sinclair.brightspace.com", "US Community Colleges"),
        ("Ivy Tech Community College", "ivytech.brightspace.com", "US Community Colleges"),
        ("Lone Star College", "lonestar.brightspace.com", "US Community Colleges"),
        ("Columbus State Community College", "cscc.brightspace.com", "US Community Colleges"),
        ("Cuyahoga Community College", "tri-c.brightspace.com", "US Community Colleges"),
        ("Salt Lake Community College", "slcc.brightspace.com", "US Community Colleges"),
        ("Pima Community College", "pima.brightspace.com", "US Community Colleges"),
        ("Century College", "century.brightspace.com", "US Community Colleges"),
        ("Anoka-Ramsey Community College", "anokaramsey.brightspace.com", "US Community Colleges"),
        ("Normandale Community College", "normandale.brightspace.com", "US Community Colleges"),
        ("North Hennepin Community College", "nhcc.brightspace.com", "US Community Colleges"),
        ("Inver Hills Community College", "inverhills.brightspace.com", "US Community Colleges"),
        ("Dakota County Technical College", "dctc.brightspace.com", "US Community Colleges"),
        ("Saint Paul College", "saintpaul.brightspace.com", "US Community Colleges"),
        ("Rochester Community & Technical College", "rctc.brightspace.com", "US Community Colleges"),
        ("South Central College", "southcentral.brightspace.com", "US Community Colleges"),
        ("Riverland Community College", "riverland.brightspace.com", "US Community Colleges"),
        ("Pine Technical & Community College", "pine.brightspace.com", "US Community Colleges"),
        ("Minnesota West Community & Technical College", "mnwest.brightspace.com", "US Community Colleges"),
        ("Ridgewater College", "ridgewater.brightspace.com", "US Community Colleges"),
        ("Northland Community & Technical College", "northlandcollege.brightspace.com", "US Community Colleges"),
        ("Lake Superior College", "lsc.brightspace.com", "US Community Colleges"),
        ("Central Lakes College", "clcmn.brightspace.com", "US Community Colleges"),
        ("Alexandria Technical & Community College", "alextech.brightspace.com", "US Community Colleges"),
        ("Hibbing Community College", "hibbing.brightspace.com", "US Community Colleges"),
        ("Itasca Community College", "itasca.brightspace.com", "US Community Colleges"),
        ("Mesabi Range College", "mesabirange.brightspace.com", "US Community Colleges"),
        ("Rainy River Community College", "rainyriver.brightspace.com", "US Community Colleges"),
        ("Vermilion Community College", "vermilion.brightspace.com", "US Community Colleges"),
        ("Northwest Technical College", "ntcmn.brightspace.com", "US Community Colleges"),
        ("Bemidji State University", "bemidjistate.brightspace.com", "US Community Colleges"),
        ("Southwest Minnesota State University", "smsu.brightspace.com", "US Community Colleges"),
        ("Winona State University", "winona.brightspace.com", "US Community Colleges"),
        ("St. Cloud State University", "stcloudstate.brightspace.com", "US Community Colleges"),
        ("Metropolitan State University", "metrostate.brightspace.com", "US Community Colleges"),
        ("Des Moines Area Community College", "dmacc.brightspace.com", "US Community Colleges"),
        ("Des Moines University", "dmu.brightspace.com", "US Community Colleges"),
        ("Maricopa Community Colleges", "maricopa.brightspace.com", "US Community Colleges"),
        ("Chandler-Gilbert Community College", "cgc.brightspace.com", "US Community Colleges"),
        ("Mesa Community College", "mesacc.brightspace.com", "US Community Colleges"),
        ("Scottsdale Community College", "scottsdalecc.brightspace.com", "US Community Colleges"),
        ("GateWay Community College", "gatewaycc.brightspace.com", "US Community Colleges"),
        ("Glendale Community College (AZ)", "glendalecc.brightspace.com", "US Community Colleges"),
        ("Paradise Valley Community College", "pvcc.brightspace.com", "US Community Colleges"),
        ("South Mountain Community College", "southmountaincc.brightspace.com", "US Community Colleges"),
        ("Rio Salado College", "riosalado.brightspace.com", "US Community Colleges"),
        ("Estrella Mountain Community College", "estrellamountain.brightspace.com", "US Community Colleges"),
        ("San Jacinto College", "sanjac.brightspace.com", "US Community Colleges"),
        ("Tarrant County College", "tccd.brightspace.com", "US Community Colleges"),
        ("Austin Community College", "austincc.brightspace.com", "US Community Colleges"),
        ("Houston Community College", "hccs.brightspace.com", "US Community Colleges"),
        ("Dallas College", "dcccd.brightspace.com", "US Community Colleges"),
        ("Collin College", "collin.brightspace.com", "US Community Colleges"),
        ("Alamo Colleges", "alamo.brightspace.com", "US Community Colleges"),
        ("Valencia College", "valenciacollege.brightspace.com", "US Community Colleges"),
        ("Broward College", "broward.brightspace.com", "US Community Colleges"),
        ("Miami Dade College", "mdc.brightspace.com", "US Community Colleges"),
        ("Palm Beach State College", "palmbeachstate.brightspace.com", "US Community Colleges"),
        ("Seminole State College", "seminolestate.brightspace.com", "US Community Colleges"),
        ("Hillsborough Community College", "hccfl.brightspace.com", "US Community Colleges"),
        ("St. Petersburg College", "spcollege.brightspace.com", "US Community Colleges"),
        ("Tallahassee Community College", "tcc.brightspace.com", "US Community Colleges"),
        ("Santa Fe College", "sfcollege.brightspace.com", "US Community Colleges"),
        ("Eastern Florida State College", "easternflorida.brightspace.com", "US Community Colleges"),
        ("Daytona State College", "daytonastate.brightspace.com", "US Community Colleges"),
        ("Northwest Florida State College", "nwfsc.brightspace.com", "US Community Colleges"),
        ("Pensacola State College", "pensacolastate.brightspace.com", "US Community Colleges"),
        ("Community College of Allegheny County", "ccac.brightspace.com", "US Community Colleges"),
        ("Community College of Philadelphia", "ccp.brightspace.com", "US Community Colleges"),
        ("Montgomery County Community College (PA)", "mc3.brightspace.com", "US Community Colleges"),
        ("Bucks County Community College", "bucks.brightspace.com", "US Community Colleges"),
        ("Delaware County Community College", "dccc.brightspace.com", "US Community Colleges"),
        ("Harrisburg Area Community College", "hacc.brightspace.com", "US Community Colleges"),
        ("Northampton Community College", "northampton.brightspace.com", "US Community Colleges"),
        ("Northern Virginia Community College", "nvcc.brightspace.com", "US Community Colleges"),
        ("Tidewater Community College", "tcc-va.brightspace.com", "US Community Colleges"),
        ("J. Sargeant Reynolds CC", "reynolds.brightspace.com", "US Community Colleges"),
        ("Piedmont Virginia CC", "pvcc-va.brightspace.com", "US Community Colleges"),
        ("Montgomery College (MD)", "montgomerycollege.brightspace.com", "US Community Colleges"),
        ("Anne Arundel Community College", "aacc.brightspace.com", "US Community Colleges"),
        ("Frederick Community College", "frederick.brightspace.com", "US Community Colleges"),
        ("Community College of Baltimore County", "ccbcmd.brightspace.com", "US Community Colleges"),
        ("Howard Community College", "howardcc.brightspace.com", "US Community Colleges"),
        ("Prince George's Community College", "pgcc.brightspace.com", "US Community Colleges"),
        ("Wake Technical Community College", "waketech.brightspace.com", "US Community Colleges"),
        ("Central Piedmont Community College", "cpcc.brightspace.com", "US Community Colleges"),
        ("Guilford Technical Community College", "gtcc.brightspace.com", "US Community Colleges"),
        ("Durham Technical Community College", "durhamtech.brightspace.com", "US Community Colleges"),
        ("Fayetteville Technical Community College", "faytechcc.brightspace.com", "US Community Colleges"),
        ("Greenville Technical College", "gvltec.brightspace.com", "US Community Colleges"),
        ("Trident Technical College", "tridenttech.brightspace.com", "US Community Colleges"),
        ("Midlands Technical College", "midlandstech.brightspace.com", "US Community Colleges"),
        ("Chattanooga State Community College", "chattanoogastate.brightspace.com", "US Community Colleges"),
        ("Nashville State Community College", "nscc-tn.brightspace.com", "US Community Colleges"),
        ("Pellissippi State Community College", "pstcc.brightspace.com", "US Community Colleges"),
        ("Jefferson State Community College", "jeffersonstate.brightspace.com", "US Community Colleges"),
        ("Calhoun Community College", "calhoun.brightspace.com", "US Community Colleges"),
        // Minnesota State System
        ("Minnesota State (All Campuses)", "minnstate.brightspace.com", "US Universities"),
        ("Minnesota State University, Mankato", "mnsu.brightspace.com", "US Universities"),
        ("Minnesota State University Moorhead", "msum.brightspace.com", "US Universities"),
        // UK & Ireland
        ("University of Greenwich", "learn.gre.ac.uk", "UK & Ireland"),
        ("University of Leeds", "minerva.leeds.ac.uk", "UK & Ireland"),
        ("University of Liverpool", "liverpool.brightspace.com", "UK & Ireland"),
        ("University of Strathclyde", "classes.myplace.strath.ac.uk", "UK & Ireland"),
        ("University of Sunderland", "sunderland.brightspace.com", "UK & Ireland"),
        ("University of Wolverhampton", "wolverhampton.brightspace.com", "UK & Ireland"),
        ("University of Brighton", "brighton.brightspace.com", "UK & Ireland"),
        ("Dublin City University", "dcu.brightspace.com", "UK & Ireland"),
        ("University of Limerick", "ul.brightspace.com", "UK & Ireland"),
        ("Technological University Dublin", "tudublin.brightspace.com", "UK & Ireland"),
        ("University College Cork", "ucc.brightspace.com", "UK & Ireland"),
        // Australia & NZ
        ("Griffith University", "learning.griffith.edu.au", "Australia & NZ"),
        ("Charles Darwin University", "learnline.cdu.edu.au", "Australia & NZ"),
        ("Deakin University", "d2l.deakin.edu.au", "Australia & NZ"),
        ("Western Sydney University", "westernsydney.brightspace.com", "Australia & NZ"),
        ("La Trobe University", "latrobe.brightspace.com", "Australia & NZ"),
        ("Victoria University (AU)", "vu.brightspace.com", "Australia & NZ"),
        ("University of Canterbury", "learn.canterbury.ac.nz", "Australia & NZ"),
        ("Massey University", "massey.brightspace.com", "Australia & NZ"),
        // Singapore
        ("Singapore Management University", "elearn.smu.edu.sg", "Singapore"),
        ("Nanyang Polytechnic", "nyp.brightspace.com", "Singapore"),
        ("Singapore Polytechnic", "sp.brightspace.com", "Singapore"),
        ("Temasek Polytechnic", "tp.brightspace.com", "Singapore"),
        ("Republic Polytechnic", "rp.brightspace.com", "Singapore"),
        ("Ngee Ann Polytechnic", "np.brightspace.com", "Singapore"),
        // Europe
        ("TU Delft", "brightspace.tudelft.nl", "Europe"),
        ("Erasmus University Rotterdam", "eur.brightspace.com", "Europe"),
        ("Vrije Universiteit Amsterdam", "vu-nl.brightspace.com", "Europe"),
        ("University of Amsterdam", "uva.brightspace.com", "Europe"),
        ("Maastricht University", "maastricht.brightspace.com", "Europe"),
        ("KU Leuven", "kuleuven.brightspace.com", "Europe"),
        ("University of Copenhagen", "absalon.ku.dk", "Europe"),
        ("Aalborg University", "aau.brightspace.com", "Europe"),
        ("University of Helsinki", "helsinki.brightspace.com", "Europe"),
        // Middle East & Asia
        ("American University of Sharjah", "aus.brightspace.com", "Middle East & Asia"),
        ("American University in Dubai", "aud.brightspace.com", "Middle East & Asia"),
        ("Zayed University", "zu.brightspace.com", "Middle East & Asia"),
        ("University of Bahrain", "uob.brightspace.com", "Middle East & Asia"),
        ("Hong Kong Polytechnic University", "polyu.brightspace.com", "Middle East & Asia"),
        ("City University of Hong Kong", "cityu.brightspace.com", "Middle East & Asia"),
        ("Chulalongkorn University", "chula.brightspace.com", "Middle East & Asia"),
        // South America & Caribbean
        ("University of the West Indies", "uwi.brightspace.com", "Caribbean & Latin America"),
        ("University of Trinidad and Tobago", "utt.brightspace.com", "Caribbean & Latin America"),
        ("Northern Caribbean University", "ncu.brightspace.com", "Caribbean & Latin America"),
        // Africa
        ("University of Cape Town", "uct.brightspace.com", "Africa"),
        ("University of the Witwatersrand", "wits.brightspace.com", "Africa"),
        ("Stellenbosch University", "sun.brightspace.com", "Africa"),
        ("University of Pretoria", "up.brightspace.com", "Africa"),
        ("University of Johannesburg", "uj.brightspace.com", "Africa"),
        ("North-West University", "nwu.brightspace.com", "Africa"),
        ("University of KwaZulu-Natal", "ukzn.brightspace.com", "Africa"),
        ("University of the Free State", "ufs.brightspace.com", "Africa"),
        ("Rhodes University", "rhodes.brightspace.com", "Africa"),
        ("Nelson Mandela University", "mandela.brightspace.com", "Africa"),
        ("Durban University of Technology", "dut.brightspace.com", "Africa"),
        ("Cape Peninsula University of Technology", "cput.brightspace.com", "Africa"),
        ("Tshwane University of Technology", "tut.brightspace.com", "Africa"),
        ("University of Lagos", "unilag.brightspace.com", "Africa"),
        ("University of Ibadan", "ui.brightspace.com", "Africa"),
        ("Covenant University", "covenant.brightspace.com", "Africa"),
        ("University of Ghana", "ug.brightspace.com", "Africa"),
        ("University of Nairobi", "uon.brightspace.com", "Africa"),
        ("Makerere University", "makerere.brightspace.com", "Africa"),
        ("University of Dar es Salaam", "udsm.brightspace.com", "Africa"),
        // India
        ("Manipal Academy of Higher Education", "manipal.brightspace.com", "India"),
        ("Amity University", "amity.brightspace.com", "India"),
        ("BITS Pilani", "bits.brightspace.com", "India"),
        ("Lovely Professional University", "lpu.brightspace.com", "India"),
        ("VIT University", "vit.brightspace.com", "India"),
        ("SRM University", "srm.brightspace.com", "India"),
        ("Symbiosis International", "symbiosis.brightspace.com", "India"),
        ("Christ University", "christuniversity.brightspace.com", "India"),
        ("Ashoka University", "ashoka.brightspace.com", "India"),
        ("O.P. Jindal Global University", "jgu.brightspace.com", "India"),
        ("Shiv Nadar University", "snu.brightspace.com", "India"),
        ("FLAME University", "flame.brightspace.com", "India"),
        ("Azim Premji University", "azimpremji.brightspace.com", "India"),
        ("Kalinga Institute of Industrial Technology", "kiit.brightspace.com", "India"),
        ("Chandigarh University", "chandigarh.brightspace.com", "India"),
        // South America
        ("Pontificia Universidad Católica de Chile", "puc.brightspace.com", "South America"),
        ("Universidad de los Andes (Colombia)", "uniandes.brightspace.com", "South America"),
        ("Universidad de Chile", "uchile.brightspace.com", "South America"),
        ("Universidade de São Paulo", "usp.brightspace.com", "South America"),
        ("Tecnológico de Monterrey", "tec.brightspace.com", "South America"),
        ("Universidad Nacional de Colombia", "unal.brightspace.com", "South America"),
        ("Universidad del Rosario", "urosario.brightspace.com", "South America"),
        ("Universidad Javeriana", "javeriana.brightspace.com", "South America"),
        ("Universidad de Buenos Aires", "uba.brightspace.com", "South America"),
        ("Universidad EAFIT", "eafit.brightspace.com", "South America"),
        ("Universidad de Concepción", "udec.brightspace.com", "South America"),
        ("Universidad del Pacífico", "up-peru.brightspace.com", "South America"),
        ("Universidad de Lima", "ulima.brightspace.com", "South America"),
        ("Universidade Estadual de Campinas", "unicamp.brightspace.com", "South America"),
        ("Universidade Federal do Rio de Janeiro", "ufrj.brightspace.com", "South America"),
        // Caribbean & Latin America (additional)
        ("University of Guyana", "uog.brightspace.com", "Caribbean & Latin America"),
        ("University of Belize", "ub.brightspace.com", "Caribbean & Latin America"),
        ("University of the Bahamas", "ub-bahamas.brightspace.com", "Caribbean & Latin America"),
        ("University of Technology Jamaica", "utech.brightspace.com", "Caribbean & Latin America"),
        ("Mona School of Business (UWI)", "msbm.brightspace.com", "Caribbean & Latin America"),
        ("St. George's University", "sgu.brightspace.com", "Caribbean & Latin America"),
        ("College of the Bahamas", "cob.brightspace.com", "Caribbean & Latin America"),
        // UK & Ireland (additional)
        ("University of Nottingham", "nottingham.brightspace.com", "UK & Ireland"),
        ("University of Sheffield", "sheffield.brightspace.com", "UK & Ireland"),
        ("University of Birmingham", "birmingham.brightspace.com", "UK & Ireland"),
        ("University of Exeter", "exeter.brightspace.com", "UK & Ireland"),
        ("University of Southampton", "southampton.brightspace.com", "UK & Ireland"),
        ("University of York", "york.brightspace.com", "UK & Ireland"),
        ("Lancaster University", "lancaster.brightspace.com", "UK & Ireland"),
        ("University of Bath", "bath.brightspace.com", "UK & Ireland"),
        ("University of Leicester", "leicester.brightspace.com", "UK & Ireland"),
        ("University of Aberdeen", "aberdeen.brightspace.com", "UK & Ireland"),
        ("University of Dundee", "dundee.brightspace.com", "UK & Ireland"),
        ("University of Stirling", "stirling.brightspace.com", "UK & Ireland"),
        ("Edinburgh Napier University", "napier.brightspace.com", "UK & Ireland"),
        ("Glasgow Caledonian University", "gcu.brightspace.com", "UK & Ireland"),
        ("University of Hertfordshire", "herts.brightspace.com", "UK & Ireland"),
        ("Coventry University", "coventry.brightspace.com", "UK & Ireland"),
        ("University of Huddersfield", "huddersfield.brightspace.com", "UK & Ireland"),
        ("University of Central Lancashire", "uclan.brightspace.com", "UK & Ireland"),
        ("University of Portsmouth", "portsmouth.brightspace.com", "UK & Ireland"),
        ("De Montfort University", "dmu.brightspace.com", "UK & Ireland"),
        ("University of Galway", "nuigalway.brightspace.com", "UK & Ireland"),
        ("Maynooth University", "maynooth.brightspace.com", "UK & Ireland"),
        ("University College Dublin", "ucd.brightspace.com", "UK & Ireland"),
        ("Trinity College Dublin", "tcd.brightspace.com", "UK & Ireland"),
        ("Waterford Institute of Technology", "wit.brightspace.com", "UK & Ireland"),
        ("Munster Technological University", "mtu.brightspace.com", "UK & Ireland"),
        ("Atlantic Technological University", "atu.brightspace.com", "UK & Ireland"),
        ("South East Technological University", "setu.brightspace.com", "UK & Ireland"),
        // Europe (additional)
        ("University of Groningen", "groningen.brightspace.com", "Europe"),
        ("Leiden University", "leiden.brightspace.com", "Europe"),
        ("Utrecht University", "utrecht.brightspace.com", "Europe"),
        ("Radboud University", "radboud.brightspace.com", "Europe"),
        ("Tilburg University", "tilburg.brightspace.com", "Europe"),
        ("Wageningen University", "wageningen.brightspace.com", "Europe"),
        ("University of Twente", "utwente.brightspace.com", "Europe"),
        ("Eindhoven University of Technology", "tue.brightspace.com", "Europe"),
        ("HAN University of Applied Sciences", "han.brightspace.com", "Europe"),
        ("Fontys University of Applied Sciences", "fontys.brightspace.com", "Europe"),
        ("Saxion University of Applied Sciences", "saxion.brightspace.com", "Europe"),
        ("Hogeschool van Amsterdam", "hva.brightspace.com", "Europe"),
        ("Hogeschool Rotterdam", "hr.brightspace.com", "Europe"),
        ("Ghent University", "ugent.brightspace.com", "Europe"),
        ("University of Antwerp", "uantwerp.brightspace.com", "Europe"),
        ("Vrije Universiteit Brussel", "vub.brightspace.com", "Europe"),
        ("Université Catholique de Louvain", "uclouvain.brightspace.com", "Europe"),
        ("Aarhus University", "aarhus.brightspace.com", "Europe"),
        ("University of Southern Denmark", "sdu.brightspace.com", "Europe"),
        ("Technical University of Denmark", "dtu.brightspace.com", "Europe"),
        ("Tampere University", "tampere.brightspace.com", "Europe"),
        ("University of Oulu", "oulu.brightspace.com", "Europe"),
        ("Stockholm University", "su.brightspace.com", "Europe"),
        ("Uppsala University", "uu.brightspace.com", "Europe"),
        ("Lund University", "lund.brightspace.com", "Europe"),
        ("University of Oslo", "uio.brightspace.com", "Europe"),
        ("University of Bergen", "uib.brightspace.com", "Europe"),
        ("Norwegian University of Science and Technology", "ntnu.brightspace.com", "Europe"),
        ("University of Iceland", "hi.brightspace.com", "Europe"),
        ("University of Vienna", "univie.brightspace.com", "Europe"),
        ("Technical University of Munich", "tum.brightspace.com", "Europe"),
        ("Universitat Politècnica de Catalunya", "upc.brightspace.com", "Europe"),
        ("Universitat de Barcelona", "ub-es.brightspace.com", "Europe"),
        ("Università di Bologna", "unibo.brightspace.com", "Europe"),
        ("Politecnico di Milano", "polimi.brightspace.com", "Europe"),
        ("University of Zurich", "uzh.brightspace.com", "Europe"),
        ("ETH Zurich", "ethz.brightspace.com", "Europe"),
        ("University of Warsaw", "uw.brightspace.com", "Europe"),
        ("Jagiellonian University", "uj-pl.brightspace.com", "Europe"),
        ("Charles University Prague", "cuni.brightspace.com", "Europe"),
        // Australia & NZ (additional)
        ("University of Melbourne", "unimelb.brightspace.com", "Australia & NZ"),
        ("University of Sydney", "usyd.brightspace.com", "Australia & NZ"),
        ("University of Queensland", "uq.brightspace.com", "Australia & NZ"),
        ("Monash University", "monash.brightspace.com", "Australia & NZ"),
        ("University of New South Wales", "unsw.brightspace.com", "Australia & NZ"),
        ("Australian National University", "anu.brightspace.com", "Australia & NZ"),
        ("University of Adelaide", "adelaide.brightspace.com", "Australia & NZ"),
        ("University of Western Australia", "uwa.brightspace.com", "Australia & NZ"),
        ("RMIT University", "rmit.brightspace.com", "Australia & NZ"),
        ("University of Technology Sydney", "uts.brightspace.com", "Australia & NZ"),
        ("Macquarie University", "macquarie.brightspace.com", "Australia & NZ"),
        ("University of Wollongong", "uow.brightspace.com", "Australia & NZ"),
        ("Curtin University", "curtin.brightspace.com", "Australia & NZ"),
        ("Swinburne University", "swinburne.brightspace.com", "Australia & NZ"),
        ("James Cook University", "jcu.brightspace.com", "Australia & NZ"),
        ("University of Tasmania", "utas.brightspace.com", "Australia & NZ"),
        ("Flinders University", "flinders.brightspace.com", "Australia & NZ"),
        ("Edith Cowan University", "ecu-au.brightspace.com", "Australia & NZ"),
        ("Murdoch University", "murdoch.brightspace.com", "Australia & NZ"),
        ("University of Auckland", "auckland.brightspace.com", "Australia & NZ"),
        ("University of Otago", "otago.brightspace.com", "Australia & NZ"),
        ("Victoria University of Wellington", "vuw.brightspace.com", "Australia & NZ"),
        ("University of Waikato", "waikato.brightspace.com", "Australia & NZ"),
        ("Auckland University of Technology", "aut.brightspace.com", "Australia & NZ"),
        ("Lincoln University NZ", "lincoln.brightspace.com", "Australia & NZ"),
        // Singapore (additional)
        ("National University of Singapore", "nus.brightspace.com", "Singapore"),
        ("Nanyang Technological University", "ntu.brightspace.com", "Singapore"),
        ("Singapore Institute of Technology", "sit.brightspace.com", "Singapore"),
        ("Singapore University of Social Sciences", "suss.brightspace.com", "Singapore"),
        ("Singapore University of Technology and Design", "sutd.brightspace.com", "Singapore"),
        // Middle East & Asia (additional)
        ("Khalifa University", "ku-ae.brightspace.com", "Middle East & Asia"),
        ("American University of Beirut", "aub.brightspace.com", "Middle East & Asia"),
        ("King Abdullah University of Science & Technology", "kaust.brightspace.com", "Middle East & Asia"),
        ("Qatar University", "qu.brightspace.com", "Middle East & Asia"),
        ("Sultan Qaboos University", "squ.brightspace.com", "Middle East & Asia"),
        ("Kuwait University", "kuniv.brightspace.com", "Middle East & Asia"),
        ("University of Sharjah", "sharjah.brightspace.com", "Middle East & Asia"),
        ("Ajman University", "ajman.brightspace.com", "Middle East & Asia"),
        ("Abu Dhabi University", "adu.brightspace.com", "Middle East & Asia"),
        ("Higher Colleges of Technology (UAE)", "hct.brightspace.com", "Middle East & Asia"),
        ("Bilkent University", "bilkent.brightspace.com", "Middle East & Asia"),
        ("Koç University", "koc.brightspace.com", "Middle East & Asia"),
        ("Sabancı University", "sabanci.brightspace.com", "Middle East & Asia"),
        ("Boğaziçi University", "boun.brightspace.com", "Middle East & Asia"),
        ("Korean Advanced Institute of Science & Technology", "kaist.brightspace.com", "Middle East & Asia"),
        ("Seoul National University", "snu-kr.brightspace.com", "Middle East & Asia"),
        ("Yonsei University", "yonsei.brightspace.com", "Middle East & Asia"),
        ("Korea University", "korea.brightspace.com", "Middle East & Asia"),
        ("Waseda University", "waseda.brightspace.com", "Middle East & Asia"),
        ("Keio University", "keio.brightspace.com", "Middle East & Asia"),
        ("University of Tokyo", "utokyo.brightspace.com", "Middle East & Asia"),
        ("National Taiwan University", "ntu-tw.brightspace.com", "Middle East & Asia"),
        ("Chinese University of Hong Kong", "cuhk.brightspace.com", "Middle East & Asia"),
        ("University of Hong Kong", "hku.brightspace.com", "Middle East & Asia"),
        ("Hong Kong University of Science & Technology", "hkust.brightspace.com", "Middle East & Asia"),
        ("Universiti Malaya", "um.brightspace.com", "Middle East & Asia"),
        ("Universiti Kebangsaan Malaysia", "ukm.brightspace.com", "Middle East & Asia"),
        ("Universiti Putra Malaysia", "upm.brightspace.com", "Middle East & Asia"),
        ("Universiti Teknologi Malaysia", "utm.brightspace.com", "Middle East & Asia"),
        ("De La Salle University", "dlsu.brightspace.com", "Middle East & Asia"),
        ("Ateneo de Manila University", "ateneo.brightspace.com", "Middle East & Asia"),
        ("University of the Philippines", "up.brightspace.com", "Middle East & Asia"),
        ("Chiang Mai University", "cmu.brightspace.com", "Middle East & Asia"),
        ("Mahidol University", "mahidol.brightspace.com", "Middle East & Asia"),
        ("Kasetsart University", "ku-th.brightspace.com", "Middle East & Asia"),
        ("Vietnam National University", "vnu.brightspace.com", "Middle East & Asia"),
        // US — Additional Community Colleges
        ("Portland Community College", "pcc.brightspace.com", "US Community Colleges"),
        ("Bellevue College", "bellevuecollege.brightspace.com", "US Community Colleges"),
        ("Green River College", "greenriver.brightspace.com", "US Community Colleges"),
        ("Highline College", "highline.brightspace.com", "US Community Colleges"),
        ("Clark College", "clark.brightspace.com", "US Community Colleges"),
        ("Spokane Falls Community College", "spokanefalls.brightspace.com", "US Community Colleges"),
        ("Columbia Basin College", "columbiabasin.brightspace.com", "US Community Colleges"),
        ("Tacoma Community College", "tacomacc.brightspace.com", "US Community Colleges"),
        ("Shoreline Community College", "shoreline.brightspace.com", "US Community Colleges"),
        ("South Puget Sound Community College", "spscc.brightspace.com", "US Community Colleges"),
        ("Renton Technical College", "rtc.brightspace.com", "US Community Colleges"),
        ("Lane Community College", "lanecc.brightspace.com", "US Community Colleges"),
        ("Chemeketa Community College", "chemeketa.brightspace.com", "US Community Colleges"),
        ("Clackamas Community College", "clackamas.brightspace.com", "US Community Colleges"),
        ("Mt. Hood Community College", "mhcc.brightspace.com", "US Community Colleges"),
        ("Linn-Benton Community College", "linnbenton.brightspace.com", "US Community Colleges"),
        ("College of Southern Nevada", "csn.brightspace.com", "US Community Colleges"),
        ("Truckee Meadows Community College", "tmcc.brightspace.com", "US Community Colleges"),
        ("College of Southern Idaho", "csi.brightspace.com", "US Community Colleges"),
        ("North Idaho College", "nic-id.brightspace.com", "US Community Colleges"),
        ("Snow College", "snow.brightspace.com", "US Community Colleges"),
        ("Dixie Technical College", "dixietech.brightspace.com", "US Community Colleges"),
        ("Front Range Community College", "frontrange.brightspace.com", "US Community Colleges"),
        ("Pikes Peak State College", "pikespeak.brightspace.com", "US Community Colleges"),
        ("Arapahoe Community College", "arapahoe.brightspace.com", "US Community Colleges"),
        ("Red Rocks Community College", "rrcc.brightspace.com", "US Community Colleges"),
        ("Community College of Denver", "ccd.brightspace.com", "US Community Colleges"),
        ("Central New Mexico Community College", "cnm.brightspace.com", "US Community Colleges"),
        ("Santa Fe Community College (NM)", "sfcc.brightspace.com", "US Community Colleges"),
        ("Clovis Community College", "clovis.brightspace.com", "US Community Colleges"),
        ("Erie Community College", "ecc.brightspace.com", "US Community Colleges"),
        ("Suffolk County Community College", "sunysuffolk.brightspace.com", "US Community Colleges"),
        ("Nassau Community College", "ncc.brightspace.com", "US Community Colleges"),
        ("Bunker Hill Community College", "bhcc.brightspace.com", "US Community Colleges"),
        ("Middlesex Community College (MA)", "middlesex.brightspace.com", "US Community Colleges"),
        ("Bristol Community College", "bristolcc.brightspace.com", "US Community Colleges"),
        ("Cape Cod Community College", "capecod.brightspace.com", "US Community Colleges"),
        ("Quinsigamond Community College", "qcc.brightspace.com", "US Community Colleges"),
        ("Manchester Community College (CT)", "mcc-ct.brightspace.com", "US Community Colleges"),
        ("Norwalk Community College", "ncc-ct.brightspace.com", "US Community Colleges"),
        ("Community College of Rhode Island", "ccri.brightspace.com", "US Community Colleges"),
        ("Community College of Vermont", "ccv.brightspace.com", "US Community Colleges"),
        ("Great Bay Community College", "greatbay.brightspace.com", "US Community Colleges"),
        ("Eastern Maine Community College", "emcc.brightspace.com", "US Community Colleges"),
        ("Southern Maine Community College", "smcc.brightspace.com", "US Community Colleges"),
        // US — Additional Universities
        ("University of Cincinnati", "uc.brightspace.com", "US Universities"),
        ("Kent State University", "kent.brightspace.com", "US Universities"),
        ("Wright State University", "wright.brightspace.com", "US Universities"),
        ("Bowling Green State University", "bgsu.brightspace.com", "US Universities"),
        ("Ohio University", "ohio.brightspace.com", "US Universities"),
        ("University of Akron", "uakron.brightspace.com", "US Universities"),
        ("Youngstown State University", "ysu.brightspace.com", "US Universities"),
        ("Cleveland State University", "csuohio.brightspace.com", "US Universities"),
        ("University of Toledo", "utoledo.brightspace.com", "US Universities"),
        ("Miami University (Ohio)", "miamioh.brightspace.com", "US Universities"),
        ("Grand Valley State University", "gvsu.brightspace.com", "US Universities"),
        ("Central Michigan University", "cmich.brightspace.com", "US Universities"),
        ("Eastern Michigan University", "emich.brightspace.com", "US Universities"),
        ("Northern Michigan University", "nmu.brightspace.com", "US Universities"),
        ("Ferris State University", "ferris.brightspace.com", "US Universities"),
        ("Saginaw Valley State University", "svsu.brightspace.com", "US Universities"),
        ("Wayne State University", "wayne.brightspace.com", "US Universities"),
        ("Oakland University", "oakland.brightspace.com", "US Universities"),
        ("Northern Illinois University", "niu.brightspace.com", "US Universities"),
        ("Southern Illinois University", "siu.brightspace.com", "US Universities"),
        ("Illinois State University", "ilstu.brightspace.com", "US Universities"),
        ("Eastern Illinois University", "eiu.brightspace.com", "US Universities"),
        ("Western Illinois University", "wiu.brightspace.com", "US Universities"),
        ("University of Wisconsin-Milwaukee", "uwm2.brightspace.com", "US Universities"),
        ("UW-Parkside", "uwparkside.brightspace.com", "US Universities"),
        ("University of Northern Iowa", "uni2.brightspace.com", "US Universities"),
        ("University of South Dakota", "usd.brightspace.com", "US Universities"),
        ("South Dakota State University", "sdsu-sd.brightspace.com", "US Universities"),
        ("North Dakota State University", "ndsu.brightspace.com", "US Universities"),
        ("Montana State University Billings", "msubillings.brightspace.com", "US Universities"),
        ("University of Mary", "umary.brightspace.com", "US Universities"),
        ("Minot State University", "minotstate.brightspace.com", "US Universities"),
        // Canada — Additional
        ("Simon Fraser University", "sfu.brightspace.com", "Western Canada"),
        ("University of Victoria", "uvic.brightspace.com", "Western Canada"),
        ("Emily Carr University of Art + Design", "ecuad.brightspace.com", "Western Canada"),
        ("Royal Roads University", "royalroads.brightspace.com", "Western Canada"),
        ("University of the Arctic", "uarctic.brightspace.com", "Western Canada"),
        ("Yukon University", "yukonu.brightspace.com", "Western Canada"),
        ("Aurora College", "auroracollege.brightspace.com", "Western Canada"),
        // Ontario (additional)
        ("OCAD University", "ocad.brightspace.com", "Ontario"),
        ("University of Ontario Institute of Technology", "uoit.brightspace.com", "Ontario"),
        ("Royal Military College of Canada", "rmc.brightspace.com", "Ontario"),
        ("Redeemer University", "redeemer.brightspace.com", "Ontario"),
        ("Tyndale University", "tyndale.brightspace.com", "Ontario"),
        ("King's University College", "kings.brightspace.com", "Ontario"),
        ("Brescia University College", "brescia.brightspace.com", "Ontario"),
        ("Huron University College", "huron.brightspace.com", "Ontario"),
        // US — Ivy League & Elite
        ("Columbia University", "courseworks.columbia.edu", "US Elite Universities"),
        ("Cornell University", "cornell.brightspace.com", "US Elite Universities"),
        ("Dartmouth College", "dartmouth.brightspace.com", "US Elite Universities"),
        ("Brown University", "brown.brightspace.com", "US Elite Universities"),
        ("University of Pennsylvania", "upenn.brightspace.com", "US Elite Universities"),
        ("Princeton University", "princeton.brightspace.com", "US Elite Universities"),
        ("Yale University", "yale.brightspace.com", "US Elite Universities"),
        ("Harvard University", "harvard.brightspace.com", "US Elite Universities"),
        ("MIT", "mit.brightspace.com", "US Elite Universities"),
        ("Stanford University", "stanford.brightspace.com", "US Elite Universities"),
        ("Duke University", "duke.brightspace.com", "US Elite Universities"),
        ("Northwestern University", "northwestern.brightspace.com", "US Elite Universities"),
        ("Rice University", "rice.brightspace.com", "US Elite Universities"),
        ("Vanderbilt University", "vanderbilt.brightspace.com", "US Elite Universities"),
        ("Emory University", "emory.brightspace.com", "US Elite Universities"),
        ("Georgetown University", "georgetown.brightspace.com", "US Elite Universities"),
        ("University of Notre Dame", "notredame.brightspace.com", "US Elite Universities"),
        ("Washington University in St. Louis", "wustl.brightspace.com", "US Elite Universities"),
        ("Carnegie Mellon University", "cmu-us.brightspace.com", "US Elite Universities"),
        ("Johns Hopkins University", "jhu.brightspace.com", "US Elite Universities"),
        ("University of Virginia", "uva-us.brightspace.com", "US Elite Universities"),
        ("University of Southern California", "usc-la.brightspace.com", "US Elite Universities"),
        ("Boston University", "bu.brightspace.com", "US Elite Universities"),
        ("Boston College", "bc.brightspace.com", "US Elite Universities"),
        ("Tufts University", "tufts.brightspace.com", "US Elite Universities"),
        ("Northeastern University", "northeastern.brightspace.com", "US Elite Universities"),
        ("New York University", "nyu.brightspace.com", "US Elite Universities"),
        ("University of Rochester", "rochester.brightspace.com", "US Elite Universities"),
        ("Case Western Reserve University", "case.brightspace.com", "US Elite Universities"),
        ("Tulane University", "tulane.brightspace.com", "US Elite Universities"),
        // US — Military & Federal
        ("United States Military Academy (West Point)", "westpoint.brightspace.com", "US Military"),
        ("United States Naval Academy", "usna.brightspace.com", "US Military"),
        ("United States Air Force Academy", "usafa.brightspace.com", "US Military"),
        ("United States Coast Guard Academy", "uscga.brightspace.com", "US Military"),
        ("United States Merchant Marine Academy", "usmma.brightspace.com", "US Military"),
        ("National Defense University", "ndu.brightspace.com", "US Military"),
        ("Air University", "airuniversity.brightspace.com", "US Military"),
        ("Naval Postgraduate School", "nps.brightspace.com", "US Military"),
        ("Army University", "armyu.brightspace.com", "US Military"),
        ("Defense Acquisition University", "dau.brightspace.com", "US Military"),
        ("Community College of the Air Force", "ccaf.brightspace.com", "US Military"),
        ("The Citadel", "citadel.brightspace.com", "US Military"),
        ("Virginia Military Institute", "vmi.brightspace.com", "US Military"),
        ("Norwich University", "norwich.brightspace.com", "US Military"),
        // US — Tribal Colleges
        ("Navajo Technical University", "navajotech.brightspace.com", "US Tribal Colleges"),
        ("Diné College", "dinecollege.brightspace.com", "US Tribal Colleges"),
        ("Haskell Indian Nations University", "haskell.brightspace.com", "US Tribal Colleges"),
        ("Salish Kootenai College", "skc.brightspace.com", "US Tribal Colleges"),
        ("Sitting Bull College", "sittingbull.brightspace.com", "US Tribal Colleges"),
        ("Oglala Lakota College", "olc.brightspace.com", "US Tribal Colleges"),
        ("Sinte Gleska University", "sintegleska.brightspace.com", "US Tribal Colleges"),
        ("United Tribes Technical College", "uttc.brightspace.com", "US Tribal Colleges"),
        ("Turtle Mountain Community College", "tm.brightspace.com", "US Tribal Colleges"),
        ("Little Big Horn College", "lbhc.brightspace.com", "US Tribal Colleges"),
        ("Chief Dull Knife College", "cdkc.brightspace.com", "US Tribal Colleges"),
        ("Fort Peck Community College", "fpcc.brightspace.com", "US Tribal Colleges"),
        ("Stone Child College", "stonechild.brightspace.com", "US Tribal Colleges"),
        ("Blackfeet Community College", "bfcc.brightspace.com", "US Tribal Colleges"),
        ("Aaniiih Nakoda College", "ancollege.brightspace.com", "US Tribal Colleges"),
        ("Bay Mills Community College", "bmcc-tribal.brightspace.com", "US Tribal Colleges"),
        ("Keweenaw Bay Ojibwa Community College", "kbocc.brightspace.com", "US Tribal Colleges"),
        ("Fond du Lac Tribal & Community College", "fdltcc.brightspace.com", "US Tribal Colleges"),
        ("Leech Lake Tribal College", "lltc.brightspace.com", "US Tribal Colleges"),
        ("White Earth Tribal & Community College", "wetcc.brightspace.com", "US Tribal Colleges"),
        ("College of Menominee Nation", "menominee.brightspace.com", "US Tribal Colleges"),
        ("Lac Courte Oreilles Ojibwe College", "lco.brightspace.com", "US Tribal Colleges"),
        // US — Art, Design & Specialized
        ("Rhode Island School of Design", "risd.brightspace.com", "US Specialized"),
        ("Pratt Institute", "pratt.brightspace.com", "US Specialized"),
        ("Parsons School of Design", "parsons.brightspace.com", "US Specialized"),
        ("School of Visual Arts", "sva.brightspace.com", "US Specialized"),
        ("California Institute of the Arts", "calarts.brightspace.com", "US Specialized"),
        ("Savannah College of Art and Design", "scad.brightspace.com", "US Specialized"),
        ("Ringling College of Art and Design", "ringling.brightspace.com", "US Specialized"),
        ("Berklee College of Music", "berklee.brightspace.com", "US Specialized"),
        ("Juilliard School", "juilliard.brightspace.com", "US Specialized"),
        ("Manhattan School of Music", "msmnyc.brightspace.com", "US Specialized"),
        ("New England Conservatory", "necmusic.brightspace.com", "US Specialized"),
        ("Culinary Institute of America", "ciachef.brightspace.com", "US Specialized"),
        ("Fashion Institute of Technology", "fitnyc.brightspace.com", "US Specialized"),
        ("Academy of Art University", "academyart.brightspace.com", "US Specialized"),
        ("Otis College of Art and Design", "otis.brightspace.com", "US Specialized"),
        ("Maryland Institute College of Art", "mica.brightspace.com", "US Specialized"),
        ("Massachusetts College of Art and Design", "massart.brightspace.com", "US Specialized"),
        ("Columbus College of Art & Design", "ccad.brightspace.com", "US Specialized"),
        ("DigiPen Institute of Technology", "digipen.brightspace.com", "US Specialized"),
        // US — Nursing & Health Sciences
        ("Chamberlain University", "chamberlain.brightspace.com", "US Health Sciences"),
        ("Rosalind Franklin University", "rosalindfranklin.brightspace.com", "US Health Sciences"),
        ("Rush University", "rush.brightspace.com", "US Health Sciences"),
        ("Samuel Merritt University", "samuelmerritt.brightspace.com", "US Health Sciences"),
        ("MCPHS University", "mcphs.brightspace.com", "US Health Sciences"),
        ("Loma Linda University", "llu.brightspace.com", "US Health Sciences"),
        ("A.T. Still University", "atsu.brightspace.com", "US Health Sciences"),
        ("Midwestern University", "midwestern.brightspace.com", "US Health Sciences"),
        ("Pacific University", "pacificu.brightspace.com", "US Health Sciences"),
        ("Touro University", "touro.brightspace.com", "US Health Sciences"),
        ("Rocky Vista University", "rockyvista.brightspace.com", "US Health Sciences"),
        ("Des Moines University", "dmu-health.brightspace.com", "US Health Sciences"),
        // US — Christian / Religious Universities
        ("Baylor University", "baylor.brightspace.com", "US Religious Universities"),
        ("Pepperdine University", "pepperdine.brightspace.com", "US Religious Universities"),
        ("Oral Roberts University", "oru.brightspace.com", "US Religious Universities"),
        ("Azusa Pacific University", "apu.brightspace.com", "US Religious Universities"),
        ("Biola University", "biola.brightspace.com", "US Religious Universities"),
        ("Abilene Christian University", "acu.brightspace.com", "US Religious Universities"),
        ("Cedarville University", "cedarville.brightspace.com", "US Religious Universities"),
        ("Wheaton College", "wheaton.brightspace.com", "US Religious Universities"),
        ("Taylor University", "taylor.brightspace.com", "US Religious Universities"),
        ("Calvin University", "calvin.brightspace.com", "US Religious Universities"),
        ("Messiah University", "messiah.brightspace.com", "US Religious Universities"),
        ("Harding University", "harding.brightspace.com", "US Religious Universities"),
        ("John Brown University", "jbu.brightspace.com", "US Religious Universities"),
        ("Lee University", "leeuniversity.brightspace.com", "US Religious Universities"),
        ("Regent University", "regent.brightspace.com", "US Religious Universities"),
        ("Bob Jones University", "bju.brightspace.com", "US Religious Universities"),
        ("Brigham Young University-Idaho", "byui.brightspace.com", "US Religious Universities"),
        ("Brigham Young University-Hawaii", "byuh.brightspace.com", "US Religious Universities"),
        // Mexico & Central America
        ("Universidad Nacional Autónoma de México", "unam.brightspace.com", "Mexico & Central America"),
        ("Instituto Politécnico Nacional", "ipn.brightspace.com", "Mexico & Central America"),
        ("Universidad de Guadalajara", "udg.brightspace.com", "Mexico & Central America"),
        ("Universidad Autónoma de Nuevo León", "uanl.brightspace.com", "Mexico & Central America"),
        ("Universidad Autónoma Metropolitana", "uam.brightspace.com", "Mexico & Central America"),
        ("Universidad Iberoamericana", "ibero.brightspace.com", "Mexico & Central America"),
        ("Universidad Anáhuac", "anahuac.brightspace.com", "Mexico & Central America"),
        ("Universidad Panamericana", "up-mx.brightspace.com", "Mexico & Central America"),
        ("Universidad del Valle de México", "uvm.brightspace.com", "Mexico & Central America"),
        ("ITESO", "iteso.brightspace.com", "Mexico & Central America"),
        ("Universidad de las Américas Puebla", "udlap.brightspace.com", "Mexico & Central America"),
        ("Universidad Autónoma de Yucatán", "uady.brightspace.com", "Mexico & Central America"),
        ("Universidad de Costa Rica", "ucr.brightspace.com", "Mexico & Central America"),
        ("Universidad de Panamá", "up-pa.brightspace.com", "Mexico & Central America"),
        ("Universidad Rafael Landívar", "url.brightspace.com", "Mexico & Central America"),
        ("Universidad del Valle de Guatemala", "uvg.brightspace.com", "Mexico & Central America"),
        ("Universidad Centroamericana", "uca-ni.brightspace.com", "Mexico & Central America"),
        ("Universidad Nacional de Honduras", "unah.brightspace.com", "Mexico & Central America"),
        ("Universidad de El Salvador", "ues.brightspace.com", "Mexico & Central America"),
        ("Universidad Tecnológica de Panamá", "utp.brightspace.com", "Mexico & Central America"),
        // Caribbean (additional)
        ("University of the West Indies — Mona", "uwimona.brightspace.com", "Caribbean & Latin America"),
        ("University of the West Indies — Cave Hill", "uwicavehill.brightspace.com", "Caribbean & Latin America"),
        ("University of the West Indies — St. Augustine", "uwista.brightspace.com", "Caribbean & Latin America"),
        ("University of the West Indies — Open Campus", "uwiopen.brightspace.com", "Caribbean & Latin America"),
        ("University of the Southern Caribbean", "usc-tt.brightspace.com", "Caribbean & Latin America"),
        ("College of the Bahamas", "cob-bs.brightspace.com", "Caribbean & Latin America"),
        ("Barbados Community College", "bcc-bb.brightspace.com", "Caribbean & Latin America"),
        ("University of Curaçao", "uoc.brightspace.com", "Caribbean & Latin America"),
        ("University of Aruba", "ua-aw.brightspace.com", "Caribbean & Latin America"),
        ("University of the Virgin Islands", "uvi.brightspace.com", "Caribbean & Latin America"),
        ("Inter American University of Puerto Rico", "inter.brightspace.com", "Caribbean & Latin America"),
        ("University of Puerto Rico", "upr.brightspace.com", "Caribbean & Latin America"),
        ("Pontifical Catholic University of Puerto Rico", "pucpr.brightspace.com", "Caribbean & Latin America"),
        ("Universidad del Turabo", "turabo.brightspace.com", "Caribbean & Latin America"),
        // South America (additional)
        ("Universidad de Buenos Aires", "uba-ar.brightspace.com", "South America"),
        ("Universidad Nacional de Córdoba", "unc.brightspace.com", "South America"),
        ("Universidad Austral", "austral.brightspace.com", "South America"),
        ("Universidad de San Andrés", "udesa.brightspace.com", "South America"),
        ("Universidade Federal de Minas Gerais", "ufmg.brightspace.com", "South America"),
        ("Universidade Federal do Rio Grande do Sul", "ufrgs.brightspace.com", "South America"),
        ("Pontificia Universidade Católica do Rio", "pucrio.brightspace.com", "South America"),
        ("Universidad de Antioquia", "udea.brightspace.com", "South America"),
        ("Universidad del Norte (Colombia)", "uninorte.brightspace.com", "South America"),
        ("Universidad de Santiago de Chile", "usach.brightspace.com", "South America"),
        ("Universidad Diego Portales", "udp.brightspace.com", "South America"),
        ("Pontificia Universidad Católica del Perú", "pucp.brightspace.com", "South America"),
        ("Universidad de los Andes (Venezuela)", "ula.brightspace.com", "South America"),
        ("Universidad Simón Bolívar", "usb.brightspace.com", "South America"),
        ("Universidad Central de Venezuela", "ucv.brightspace.com", "South America"),
        ("Universidad de la República (Uruguay)", "udelar.brightspace.com", "South America"),
        ("Universidad ORT Uruguay", "ort.brightspace.com", "South America"),
        ("Universidad Católica Boliviana", "ucb.brightspace.com", "South America"),
        ("Universidad Mayor de San Andrés", "umsa.brightspace.com", "South America"),
        ("Universidad San Francisco de Quito", "usfq.brightspace.com", "South America"),
        ("Escuela Politécnica Nacional", "epn.brightspace.com", "South America"),
        ("Universidad Nacional de Asunción", "una-py.brightspace.com", "South America"),
        // Africa (additional)
        ("University of Ibadan", "ui-ng.brightspace.com", "Africa"),
        ("Obafemi Awolowo University", "oau.brightspace.com", "Africa"),
        ("Ahmadu Bello University", "abu.brightspace.com", "Africa"),
        ("University of Benin", "uniben.brightspace.com", "Africa"),
        ("University of Port Harcourt", "uniport.brightspace.com", "Africa"),
        ("University of Ilorin", "unilorin.brightspace.com", "Africa"),
        ("Federal University of Technology Minna", "futminna.brightspace.com", "Africa"),
        ("Lagos State University", "lasu.brightspace.com", "Africa"),
        ("Babcock University", "babcock.brightspace.com", "Africa"),
        ("Pan-Atlantic University", "pau.brightspace.com", "Africa"),
        ("University of Nairobi", "uon-ke.brightspace.com", "Africa"),
        ("Kenyatta University", "ku-ke.brightspace.com", "Africa"),
        ("Strathmore University", "strathmore.brightspace.com", "Africa"),
        ("Jomo Kenyatta University", "jkuat.brightspace.com", "Africa"),
        ("Moi University", "mu-ke.brightspace.com", "Africa"),
        ("Makerere University", "mak-ug.brightspace.com", "Africa"),
        ("University of Rwanda", "ur.brightspace.com", "Africa"),
        ("University of Dar es Salaam", "udsm-tz.brightspace.com", "Africa"),
        ("Addis Ababa University", "aau-et.brightspace.com", "Africa"),
        ("University of Botswana", "ub-bw.brightspace.com", "Africa"),
        ("University of Zambia", "unza.brightspace.com", "Africa"),
        ("University of Zimbabwe", "uz.brightspace.com", "Africa"),
        ("University of Malawi", "unima.brightspace.com", "Africa"),
        ("University of Mauritius", "uom-mu.brightspace.com", "Africa"),
        ("University of Namibia", "unam-na.brightspace.com", "Africa"),
        ("University of Sierra Leone", "usl.brightspace.com", "Africa"),
        ("University of Liberia", "ul-lr.brightspace.com", "Africa"),
        ("Kwame Nkrumah University of Science & Technology", "knust.brightspace.com", "Africa"),
        ("University of Cape Coast", "ucc-gh.brightspace.com", "Africa"),
        ("Ashesi University", "ashesi.brightspace.com", "Africa"),
        ("Université Cheikh Anta Diop", "ucad.brightspace.com", "Africa"),
        ("University of the Witwatersrand", "wits-za.brightspace.com", "Africa"),
        ("Walter Sisulu University", "wsu-za.brightspace.com", "Africa"),
        ("University of Fort Hare", "ufh.brightspace.com", "Africa"),
        ("University of Venda", "univen.brightspace.com", "Africa"),
        ("University of Limpopo", "ul-za.brightspace.com", "Africa"),
        ("Mangosuthu University of Technology", "mut.brightspace.com", "Africa"),
        ("Central University of Technology", "cut.brightspace.com", "Africa"),
        ("Vaal University of Technology", "vut.brightspace.com", "Africa"),
        // Pacific Islands
        ("University of the South Pacific", "usp.brightspace.com", "Pacific Islands"),
        ("University of Fiji", "unifiji.brightspace.com", "Pacific Islands"),
        ("Fiji National University", "fnu.brightspace.com", "Pacific Islands"),
        ("University of Papua New Guinea", "upng.brightspace.com", "Pacific Islands"),
        ("Papua New Guinea University of Technology", "unitech.brightspace.com", "Pacific Islands"),
        ("National University of Samoa", "nus-ws.brightspace.com", "Pacific Islands"),
        ("University of Guam", "uog-gu.brightspace.com", "Pacific Islands"),
        ("University of Hawaii Maui College", "uhmc.brightspace.com", "Pacific Islands"),
        ("University of Hawaii Hilo", "uhh.brightspace.com", "Pacific Islands"),
        ("Chaminade University of Honolulu", "chaminade.brightspace.com", "Pacific Islands"),
        ("Hawaii Pacific University", "hpu.brightspace.com", "Pacific Islands"),
        // India (additional)
        ("Indian Institute of Technology Bombay", "iitb.brightspace.com", "India"),
        ("Indian Institute of Technology Delhi", "iitd.brightspace.com", "India"),
        ("Indian Institute of Technology Madras", "iitm.brightspace.com", "India"),
        ("Indian Institute of Technology Kanpur", "iitk.brightspace.com", "India"),
        ("Indian Institute of Technology Kharagpur", "iitkgp.brightspace.com", "India"),
        ("Indian Institute of Science", "iisc.brightspace.com", "India"),
        ("Indian Institute of Management Ahmedabad", "iima.brightspace.com", "India"),
        ("Indian Institute of Management Bangalore", "iimb.brightspace.com", "India"),
        ("Indian Institute of Management Calcutta", "iimc.brightspace.com", "India"),
        ("Jawaharlal Nehru University", "jnu.brightspace.com", "India"),
        ("University of Delhi", "du.brightspace.com", "India"),
        ("University of Mumbai", "mu-in.brightspace.com", "India"),
        ("Anna University", "annauniv.brightspace.com", "India"),
        ("Savitribai Phule Pune University", "sppu.brightspace.com", "India"),
        ("IIIT Hyderabad", "iiith.brightspace.com", "India"),
        ("Thapar Institute of Engineering", "thapar.brightspace.com", "India"),
        ("Jadavpur University", "jadavpur.brightspace.com", "India"),
        ("Banaras Hindu University", "bhu.brightspace.com", "India"),
        ("Aligarh Muslim University", "amu.brightspace.com", "India"),
        ("Jamia Millia Islamia", "jmi.brightspace.com", "India"),
        // Canada — Quebec (additional)
        ("Université de Montréal", "udem.brightspace.com", "Quebec"),
        ("Université Laval", "ulaval.brightspace.com", "Quebec"),
        ("Université de Sherbrooke", "usherbrooke.brightspace.com", "Quebec"),
        ("Université du Québec à Montréal", "uqam.brightspace.com", "Quebec"),
        ("École de technologie supérieure", "etsmtl.brightspace.com", "Quebec"),
        ("Polytechnique Montréal", "polymtl.brightspace.com", "Quebec"),
        ("HEC Montréal", "hec.brightspace.com", "Quebec"),
        ("Collège de Bois-de-Boulogne", "bdeb.brightspace.com", "Quebec"),
        ("Collège André-Grasset", "grasset.brightspace.com", "Quebec"),
        ("Collège LaSalle", "clasalle.brightspace.com", "Quebec"),
        ("Cégep du Vieux Montréal", "cvm.brightspace.com", "Quebec"),
        ("Cégep de Saint-Laurent", "cegepsl.brightspace.com", "Quebec"),
        ("Cégep de Sherbrooke", "cegepsherbrooke.brightspace.com", "Quebec"),
        // Canada — Atlantic (additional)
        ("Saint Mary's University", "smu.brightspace.com", "Atlantic"),
        ("University of Prince Edward Island", "upei-ca.brightspace.com", "Atlantic"),
        ("Mount Allison University", "mta-ca.brightspace.com", "Atlantic"),
        ("University of Moncton", "umoncton.brightspace.com", "Atlantic"),
        ("Crandall University", "crandall.brightspace.com", "Atlantic"),
        ("New Brunswick Community College", "nbcc-ca.brightspace.com", "Atlantic"),
        ("Nova Scotia Community College", "nscc-ca.brightspace.com", "Atlantic"),
        // UK (additional)
        ("University of Manchester", "manchester.brightspace.com", "UK & Ireland"),
        ("University of Edinburgh", "edinburgh.brightspace.com", "UK & Ireland"),
        ("King's College London", "kcl.brightspace.com", "UK & Ireland"),
        ("University of Bristol", "bristol.brightspace.com", "UK & Ireland"),
        ("University of Warwick", "warwick.brightspace.com", "UK & Ireland"),
        ("University of Glasgow", "glasgow.brightspace.com", "UK & Ireland"),
        ("University of St Andrews", "standrews.brightspace.com", "UK & Ireland"),
        ("Queen's University Belfast", "qub.brightspace.com", "UK & Ireland"),
        ("Cardiff University", "cardiff.brightspace.com", "UK & Ireland"),
        ("Swansea University", "swansea.brightspace.com", "UK & Ireland"),
        ("Aberystwyth University", "aber.brightspace.com", "UK & Ireland"),
        ("Bangor University", "bangor.brightspace.com", "UK & Ireland"),
        ("University of East Anglia", "uea.brightspace.com", "UK & Ireland"),
        ("University of Essex", "essex.brightspace.com", "UK & Ireland"),
        ("University of Kent", "kent-uk.brightspace.com", "UK & Ireland"),
        ("University of Surrey", "surrey.brightspace.com", "UK & Ireland"),
        ("University of Sussex", "sussex.brightspace.com", "UK & Ireland"),
        ("Loughborough University", "lboro.brightspace.com", "UK & Ireland"),
        ("Aston University", "aston.brightspace.com", "UK & Ireland"),
        ("Brunel University London", "brunel.brightspace.com", "UK & Ireland"),
        ("City University of London", "city.brightspace.com", "UK & Ireland"),
        ("Goldsmiths University of London", "goldsmiths.brightspace.com", "UK & Ireland"),
        ("Middlesex University", "mdx.brightspace.com", "UK & Ireland"),
        ("University of Roehampton", "roehampton.brightspace.com", "UK & Ireland"),
        ("University of Westminster", "westminster.brightspace.com", "UK & Ireland"),
        ("University of the West of England", "uwe.brightspace.com", "UK & Ireland"),
        ("Oxford Brookes University", "brookes.brightspace.com", "UK & Ireland"),
        ("University of Plymouth", "plymouth.brightspace.com", "UK & Ireland"),
        ("Keele University", "keele.brightspace.com", "UK & Ireland"),
        ("Staffordshire University", "staffs.brightspace.com", "UK & Ireland"),
        ("University of Northampton", "northampton.brightspace.com", "UK & Ireland"),
        ("University of Derby", "derby.brightspace.com", "UK & Ireland"),
        ("Nottingham Trent University", "ntu.brightspace.com", "UK & Ireland"),
        ("Sheffield Hallam University", "shu-uk.brightspace.com", "UK & Ireland"),
        ("Leeds Beckett University", "leedsbeckett.brightspace.com", "UK & Ireland"),
        ("Manchester Metropolitan University", "mmu.brightspace.com", "UK & Ireland"),
        ("Liverpool John Moores University", "ljmu.brightspace.com", "UK & Ireland"),
        ("University of Salford", "salford.brightspace.com", "UK & Ireland"),
        ("Teesside University", "teesside.brightspace.com", "UK & Ireland"),
        ("University of Northumbria", "northumbria.brightspace.com", "UK & Ireland"),
        ("University of Bolton", "bolton.brightspace.com", "UK & Ireland"),
        ("University of Cumbria", "cumbria.brightspace.com", "UK & Ireland"),
        ("Edge Hill University", "edgehill.brightspace.com", "UK & Ireland"),
        ("University of Chester", "chester.brightspace.com", "UK & Ireland"),
        ("Robert Gordon University", "rgu.brightspace.com", "UK & Ireland"),
        ("Queen Margaret University", "qmu.brightspace.com", "UK & Ireland"),
        ("University of the Highlands and Islands", "uhi.brightspace.com", "UK & Ireland"),
        // Ireland (additional)
        ("University of Limerick", "ul-ie.brightspace.com", "UK & Ireland"),
        ("Dundalk Institute of Technology", "dkit.brightspace.com", "UK & Ireland"),
        ("Letterkenny Institute of Technology", "lyit.brightspace.com", "UK & Ireland"),
        ("Galway-Mayo Institute of Technology", "gmit.brightspace.com", "UK & Ireland"),
        ("Institute of Technology Sligo", "itsligo.brightspace.com", "UK & Ireland"),
        ("Institute of Technology Carlow", "itcarlow.brightspace.com", "UK & Ireland"),
        ("Institute of Technology Tralee", "ittralee.brightspace.com", "UK & Ireland"),
        ("Cork Institute of Technology", "cit.brightspace.com", "UK & Ireland"),
        // Europe (additional)
        ("University of Barcelona", "ub-cat.brightspace.com", "Europe"),
        ("Universitat Autònoma de Barcelona", "uab.brightspace.com", "Europe"),
        ("Universidad Complutense de Madrid", "ucm.brightspace.com", "Europe"),
        ("Universidad Autónoma de Madrid", "uam-es.brightspace.com", "Europe"),
        ("Universidade de Lisboa", "ulisboa.brightspace.com", "Europe"),
        ("Universidade do Porto", "uporto.brightspace.com", "Europe"),
        ("Universidade de Coimbra", "uc-pt.brightspace.com", "Europe"),
        ("Università degli Studi di Roma La Sapienza", "uniroma1.brightspace.com", "Europe"),
        ("Università degli Studi di Padova", "unipd.brightspace.com", "Europe"),
        ("Università degli Studi di Milano", "unimi.brightspace.com", "Europe"),
        ("Ludwig Maximilian University of Munich", "lmu.brightspace.com", "Europe"),
        ("Humboldt University of Berlin", "hu-berlin.brightspace.com", "Europe"),
        ("Freie Universität Berlin", "fu-berlin.brightspace.com", "Europe"),
        ("RWTH Aachen University", "rwth.brightspace.com", "Europe"),
        ("University of Heidelberg", "uni-heidelberg.brightspace.com", "Europe"),
        ("University of Göttingen", "uni-goettingen.brightspace.com", "Europe"),
        ("University of Freiburg", "uni-freiburg.brightspace.com", "Europe"),
        ("University of Tübingen", "uni-tuebingen.brightspace.com", "Europe"),
        ("TU Berlin", "tu-berlin.brightspace.com", "Europe"),
        ("TU Dresden", "tu-dresden.brightspace.com", "Europe"),
        ("KIT Karlsruhe", "kit.brightspace.com", "Europe"),
        ("University of Bern", "unibe.brightspace.com", "Europe"),
        ("University of Geneva", "unige.brightspace.com", "Europe"),
        ("University of Lausanne", "unil.brightspace.com", "Europe"),
        ("EPFL", "epfl.brightspace.com", "Europe"),
        ("Sorbonne University", "sorbonne.brightspace.com", "Europe"),
        ("Sciences Po", "sciencespo.brightspace.com", "Europe"),
        ("École Normale Supérieure", "ens.brightspace.com", "Europe"),
        ("HEC Paris", "hecparis.brightspace.com", "Europe"),
        ("ESSEC Business School", "essec.brightspace.com", "Europe"),
        ("Jagiellonian University", "uj-krakow.brightspace.com", "Europe"),
        ("Warsaw University of Technology", "pw.brightspace.com", "Europe"),
        ("AGH University of Science and Technology", "agh.brightspace.com", "Europe"),
        ("Czech Technical University in Prague", "cvut.brightspace.com", "Europe"),
        ("Masaryk University", "muni.brightspace.com", "Europe"),
        ("University of Tartu", "ut-ee.brightspace.com", "Europe"),
        ("Riga Technical University", "rtu.brightspace.com", "Europe"),
        ("Vilnius University", "vu-lt.brightspace.com", "Europe"),
        ("University of Zagreb", "unizg.brightspace.com", "Europe"),
        ("University of Ljubljana", "uni-lj.brightspace.com", "Europe"),
        ("University of Belgrade", "bg-ac.brightspace.com", "Europe"),
        ("Boğaziçi University", "boun-tr.brightspace.com", "Europe"),
        ("Middle East Technical University", "metu.brightspace.com", "Europe"),
        ("Istanbul Technical University", "itu.brightspace.com", "Europe"),
        // Middle East (additional)
        ("King Fahd University of Petroleum & Minerals", "kfupm.brightspace.com", "Middle East & Asia"),
        ("King Saud University", "ksu-sa.brightspace.com", "Middle East & Asia"),
        ("Princess Nourah bint Abdulrahman University", "pnu.brightspace.com", "Middle East & Asia"),
        ("King Abdulaziz University", "kau.brightspace.com", "Middle East & Asia"),
        ("University of Sharjah", "sharjah-ae.brightspace.com", "Middle East & Asia"),
        ("American University in Cairo", "aucegypt.brightspace.com", "Middle East & Asia"),
        ("Cairo University", "cu-eg.brightspace.com", "Middle East & Asia"),
        ("Ain Shams University", "asu-eg.brightspace.com", "Middle East & Asia"),
        ("German University in Cairo", "guc.brightspace.com", "Middle East & Asia"),
        ("Lebanese American University", "lau.brightspace.com", "Middle East & Asia"),
        ("Université Saint-Joseph de Beyrouth", "usj.brightspace.com", "Middle East & Asia"),
        ("Jordan University of Science & Technology", "just.brightspace.com", "Middle East & Asia"),
        ("University of Jordan", "ju.brightspace.com", "Middle East & Asia"),
        ("Birzeit University", "birzeit.brightspace.com", "Middle East & Asia"),
        ("University of Bahrain", "uob-bh.brightspace.com", "Middle East & Asia"),
        // East & Southeast Asia (additional)
        ("Tsinghua University", "tsinghua.brightspace.com", "Middle East & Asia"),
        ("Peking University", "pku.brightspace.com", "Middle East & Asia"),
        ("Fudan University", "fudan.brightspace.com", "Middle East & Asia"),
        ("Shanghai Jiao Tong University", "sjtu.brightspace.com", "Middle East & Asia"),
        ("Zhejiang University", "zju.brightspace.com", "Middle East & Asia"),
        ("University of Science & Technology of China", "ustc.brightspace.com", "Middle East & Asia"),
        ("Nanjing University", "nju.brightspace.com", "Middle East & Asia"),
        ("Kyoto University", "kyoto.brightspace.com", "Middle East & Asia"),
        ("Osaka University", "osaka.brightspace.com", "Middle East & Asia"),
        ("Tohoku University", "tohoku.brightspace.com", "Middle East & Asia"),
        ("Tokyo Institute of Technology", "titech.brightspace.com", "Middle East & Asia"),
        ("Kyushu University", "kyushu.brightspace.com", "Middle East & Asia"),
        ("Hokkaido University", "hokudai.brightspace.com", "Middle East & Asia"),
        ("Nagoya University", "nagoya.brightspace.com", "Middle East & Asia"),
        ("Pohang University of Science & Technology", "postech.brightspace.com", "Middle East & Asia"),
        ("Sungkyunkwan University", "skku.brightspace.com", "Middle East & Asia"),
        ("Hanyang University", "hanyang.brightspace.com", "Middle East & Asia"),
        ("Sogang University", "sogang.brightspace.com", "Middle East & Asia"),
        ("Chung-Ang University", "cau-kr.brightspace.com", "Middle East & Asia"),
        ("National Cheng Kung University", "ncku.brightspace.com", "Middle East & Asia"),
        ("National Tsing Hua University", "nthu.brightspace.com", "Middle East & Asia"),
        ("National Chiao Tung University", "nctu.brightspace.com", "Middle East & Asia"),
        ("Universitas Indonesia", "ui-id.brightspace.com", "Middle East & Asia"),
        ("Institut Teknologi Bandung", "itb.brightspace.com", "Middle East & Asia"),
        ("Universitas Gadjah Mada", "ugm.brightspace.com", "Middle East & Asia"),
        ("Chulalongkorn University", "chula-th.brightspace.com", "Middle East & Asia"),
        ("Thammasat University", "thammasat.brightspace.com", "Middle East & Asia"),
        ("University of the Philippines Diliman", "upd.brightspace.com", "Middle East & Asia"),
        ("Ho Chi Minh City University of Technology", "hcmut.brightspace.com", "Middle East & Asia"),
        ("Hanoi University of Science & Technology", "hust-vn.brightspace.com", "Middle East & Asia"),
        // US — Additional Community Colleges (Midwest & South)
        ("Cuyahoga Community College", "cuyahoga.brightspace.com", "US Community Colleges"),
        ("Lakeland Community College", "lakelandcc.brightspace.com", "US Community Colleges"),
        ("Lorain County Community College", "lorainccc.brightspace.com", "US Community Colleges"),
        ("Stark State College", "starkstate.brightspace.com", "US Community Colleges"),
        ("Northwest State Community College", "northweststate.brightspace.com", "US Community Colleges"),
        ("Terra State Community College", "terrastate.brightspace.com", "US Community Colleges"),
        ("Hocking College", "hocking.brightspace.com", "US Community Colleges"),
        ("Clark State College", "clarkstate.brightspace.com", "US Community Colleges"),
        ("Edison State Community College", "edisonohio.brightspace.com", "US Community Colleges"),
        ("Owens Community College", "owens.brightspace.com", "US Community Colleges"),
        ("Joliet Junior College", "jjc.brightspace.com", "US Community Colleges"),
        ("College of DuPage", "cod.brightspace.com", "US Community Colleges"),
        ("Harper College", "harpercollege.brightspace.com", "US Community Colleges"),
        ("Moraine Valley Community College", "morainevalley.brightspace.com", "US Community Colleges"),
        ("College of Lake County", "clcillinois.brightspace.com", "US Community Colleges"),
        ("Elgin Community College", "elgin.brightspace.com", "US Community Colleges"),
        ("Waubonsee Community College", "waubonsee.brightspace.com", "US Community Colleges"),
        ("McHenry County College", "mchenry.brightspace.com", "US Community Colleges"),
        ("Heartland Community College", "heartland.brightspace.com", "US Community Colleges"),
        ("Richland Community College", "richland.brightspace.com", "US Community Colleges"),
        ("Madison Area Technical College", "matc.brightspace.com", "US Community Colleges"),
        ("Fox Valley Technical College", "fvtc.brightspace.com", "US Community Colleges"),
        ("Milwaukee Area Technical College", "matcmilw.brightspace.com", "US Community Colleges"),
        ("Gateway Technical College", "gtc.brightspace.com", "US Community Colleges"),
        ("Northeast Wisconsin Technical College", "nwtc.brightspace.com", "US Community Colleges"),
        ("Kirkwood Community College", "kirkwood.brightspace.com", "US Community Colleges"),
        ("Indian Hills Community College", "indianhills.brightspace.com", "US Community Colleges"),
        ("Hawkeye Community College", "hawkeye.brightspace.com", "US Community Colleges"),
        ("Southeast Community College (NE)", "southeast.brightspace.com", "US Community Colleges"),
        ("Metropolitan Community College (NE)", "mccneb.brightspace.com", "US Community Colleges"),
        ("Central Community College (NE)", "cccneb.brightspace.com", "US Community Colleges"),
        ("Johnson County Community College", "jccc.brightspace.com", "US Community Colleges"),
        ("Tulsa Community College", "tulsacc.brightspace.com", "US Community Colleges"),
        ("Oklahoma City Community College", "occc.brightspace.com", "US Community Colleges"),
        ("Ozarks Technical Community College", "otc.brightspace.com", "US Community Colleges"),
        ("St. Louis Community College", "stlcc.brightspace.com", "US Community Colleges"),
        ("Metropolitan Community College (MO)", "mcckc.brightspace.com", "US Community Colleges"),
        ("Northwest Mississippi Community College", "northwestms.brightspace.com", "US Community Colleges"),
        ("Hinds Community College", "hinds.brightspace.com", "US Community Colleges"),
        ("Pearl River Community College", "prcc.brightspace.com", "US Community Colleges"),
        ("Delgado Community College", "dcc.brightspace.com", "US Community Colleges"),
        ("Bossier Parish Community College", "bpcc.brightspace.com", "US Community Colleges"),
        ("NorthWest Arkansas Community College", "nwacc.brightspace.com", "US Community Colleges"),
        ("Pulaski Technical College", "pulaskitech.brightspace.com", "US Community Colleges"),
    ]

    private var filteredSuggestions: [(name: String, url: String, region: String)] {
        let query = viewModel.institutionURL.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return commonInstitutions }
        return commonInstitutions.filter {
            $0.name.lowercased().contains(query) || $0.url.lowercased().contains(query) || $0.region.lowercased().contains(query)
        }
    }

    var body: some View {
        Group {
            if !viewModel.isSignedIn && !viewModel.sessionExpired {
                signInView
            } else if viewModel.sessionExpired {
                sessionExpiredView
            } else {
                connectedView
            }
        }
        .navigationTitle("Brightspace")
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $viewModel.showSetupSheet) {
            BrightspaceSetupSheet(viewModel: viewModel)
        }
        .fullScreenCover(isPresented: $viewModel.showWebLogin) {
            BSWebLoginView(
                institutionURL: viewModel.institutionURL,
                onLoginSuccess: { cookies in
                    let schoolName = commonInstitutions.first(where: {
                        $0.url.lowercased() == viewModel.institutionURL.lowercased()
                    })?.name ?? viewModel.institutionURL
                    viewModel.saveRecentSchool(name: schoolName, url: viewModel.institutionURL)
                    viewModel.handleWebLoginSuccess(cookies: cookies)
                },
                onDismiss: {
                    viewModel.handleWebLoginDismiss()
                }
            )
        }
        .sheet(isPresented: $viewModel.showAdvancedSetup) {
            BrightspaceAdvancedSetupSheet(viewModel: viewModel)
        }
        .task {
            if viewModel.isSignedIn {
                await viewModel.refreshIfNeeded()
            }
        }
    }

    private var sessionExpiredView: some View {
        ScrollView {
            VStack(spacing: 24) {
                Spacer().frame(height: 24)

                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [.orange.opacity(0.15), .orange.opacity(0.03), .clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 65
                            )
                        )
                        .frame(width: 120, height: 120)

                    Image(systemName: "exclamationmark.arrow.circlepath")
                        .font(.system(size: 40))
                        .foregroundStyle(
                            LinearGradient(colors: [.orange, .red.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .symbolEffect(.bounce, options: .nonRepeating)
                }

                VStack(spacing: 8) {
                    Text("Session Expired")
                        .font(.title2.bold())

                    Text("Your Brightspace session has expired.\nSign in again to continue syncing.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }

                if let profile = viewModel.userProfile {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [.orange, .red.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 44, height: 44)
                            Text(String(profile.displayName.prefix(2)).uppercased())
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(profile.displayName)
                                .font(.subheadline.weight(.semibold))
                            Text(viewModel.institutionURL)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer()
                        if viewModel.isValidatingSession {
                            ProgressView()
                                .controlSize(.small)
                                .tint(.orange)
                        } else {
                            Image(systemName: "wifi.exclamationmark")
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                    }
                    .padding(14)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 14))
                    .padding(.horizontal)
                }

                VStack(spacing: 12) {
                    Button {
                        viewModel.reconnect()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.right.circle.fill")
                            Text("Sign In Again")
                                .font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(
                            LinearGradient(colors: [.orange, .red.opacity(0.85)], startPoint: .leading, endPoint: .trailing)
                        )
                        .clipShape(.rect(cornerRadius: 14))
                        .shadow(color: .orange.opacity(0.2), radius: 8, y: 4)
                    }
                    .sensoryFeedback(.impact(weight: .medium), trigger: viewModel.showWebLogin)

                    Button {
                        Task { await viewModel.tryAutoReconnect() }
                    } label: {
                        HStack(spacing: 6) {
                            if viewModel.isValidatingSession {
                                ProgressView()
                                    .controlSize(.mini)
                                    .tint(.orange)
                            } else {
                                Image(systemName: "arrow.clockwise")
                                    .font(.caption)
                            }
                            Text(viewModel.isValidatingSession ? "Reconnecting..." : "Try Reconnecting")
                                .font(.subheadline.weight(.medium))
                        }
                        .foregroundStyle(.orange)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(Color.orange.opacity(0.08))
                        .clipShape(.rect(cornerRadius: 12))
                    }
                    .disabled(viewModel.isValidatingSession)
                }
                .padding(.horizontal)

                Button(role: .destructive) {
                    viewModel.signOut()
                } label: {
                    Text("Sign Out Instead")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }

                if !viewModel.activeCourses.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Image(systemName: "externaldrive.fill.badge.checkmark")
                                .font(.caption)
                                .foregroundStyle(.blue)
                            Text("Cached data still available")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                        Text("\(viewModel.activeCourses.count) courses \u{00B7} \(viewModel.totalUpcomingCount) upcoming")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.blue.opacity(0.06))
                    .clipShape(.rect(cornerRadius: 12))
                    .padding(.horizontal)
                }

                Spacer()
            }
        }
        .background(Color(.systemGroupedBackground))
        .task {
            await viewModel.tryAutoReconnect()
        }
    }

    private var signInView: some View {
        ScrollView {
            VStack(spacing: 0) {
                signInHeroSection
                signInClipboardSection
                signInRecentSection
                signInSearchSection
                signInErrorSection
                signInFooterSection
                Spacer().frame(height: 40)
            }
            .animation(.snappy(duration: 0.25), value: showSuggestions)
            .animation(.snappy(duration: 0.25), value: viewModel.signInError != nil)
            .animation(.snappy(duration: 0.25), value: clipboardURL != nil)
        }
        .background(Color(.systemGroupedBackground))
        .onTapGesture {
            showSuggestions = false
        }
        .onAppear {
            withAnimation(.spring(duration: 0.5, bounce: 0.25).delay(0.1)) {
                heroAnimated = true
            }
            detectClipboardURL()
        }
        .sheet(isPresented: $showSchoolPicker) {
            BSSchoolPickerSheet(institutions: commonInstitutions) { institution in
                viewModel.institutionURL = institution.url
                urlValidationState = .valid
                showSuggestions = false
                viewModel.saveRecentSchool(name: institution.name, url: institution.url)
                showSchoolPicker = false
            }
        }
    }

    private var signInHeroSection: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [.orange.opacity(0.12), .orange.opacity(0.04), .clear],
                            center: .center,
                            startRadius: 10,
                            endRadius: 55
                        )
                    )
                    .frame(width: 100, height: 100)
                    .scaleEffect(heroAnimated ? 1 : 0.6)
                    .opacity(heroAnimated ? 1 : 0)

                Image(systemName: "graduationcap.fill")
                    .font(.system(size: 38))
                    .foregroundStyle(
                        LinearGradient(colors: [.orange, .orange.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .scaleEffect(heroAnimated ? 1 : 0.4)
                    .opacity(heroAnimated ? 1 : 0)
            }

            VStack(spacing: 6) {
                Text("Connect Brightspace")
                    .font(.title2.bold())
                Text("Sign in with your school's LMS to sync\ncourses, grades, and deadlines.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .opacity(heroAnimated ? 1 : 0)
            .offset(y: heroAnimated ? 0 : 8)
        }
        .padding(.top, 32)
        .padding(.bottom, 24)
    }

    @ViewBuilder
    private var signInClipboardSection: some View {
        if let clipboard = clipboardURL {
            Button {
                viewModel.institutionURL = clipboard
                urlValidationState = .valid
                clipboardURL = nil
                viewModel.startWebLogin()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "doc.on.clipboard.fill")
                        .font(.subheadline)
                        .foregroundStyle(.orange)

                    VStack(alignment: .leading, spacing: 1) {
                        Text("Detected from clipboard")
                            .font(.caption.weight(.semibold))
                        Text(clipboard)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Spacer()

                    Text("Open")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.orange)
                        .clipShape(Capsule())
                }
                .padding(12)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 14))
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    @ViewBuilder
    private var signInRecentSection: some View {
        if !viewModel.recentSchools.isEmpty && !showSuggestions {
            VStack(spacing: 8) {
                HStack {
                    Text("Continue with")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                }
                .padding(.horizontal, 20)

                ForEach(viewModel.recentSchools, id: \.url) { school in
                    signInRecentSchoolRow(school)
                        .padding(.horizontal, 16)
                }

                HStack {
                    Rectangle().fill(Color(.separator).opacity(0.4)).frame(height: 0.5)
                    Text("or").font(.caption).foregroundStyle(.tertiary)
                    Rectangle().fill(Color(.separator).opacity(0.4)).frame(height: 0.5)
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
            }
            .padding(.bottom, 16)
            .transition(.opacity)
        }
    }

    private func signInRecentSchoolRow(_ school: (name: String, url: String)) -> some View {
        Button {
            viewModel.institutionURL = school.url
            urlValidationState = .valid
            viewModel.startWebLogin()
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(
                            LinearGradient(colors: [.orange, .orange.opacity(0.75)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .frame(width: 42, height: 42)
                    Text(String(school.name.prefix(1)).uppercased())
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(school.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(school.url)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: "arrow.right.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.orange.opacity(0.5))
            }
            .padding(12)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 14))
        }
    }

    private var signInSearchSection: some View {
        VStack(spacing: 12) {
            signInSearchField
            signInSuggestionsList
            signInContinueButton
            signInBrowseButton
        }
    }

    private var signInSearchField: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text("Find your school")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                if urlValidationState == .valid {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption2)
                        Text("Valid")
                            .font(.caption2.weight(.medium))
                    }
                    .foregroundStyle(.green)
                    .transition(.scale.combined(with: .opacity))
                } else if urlValidationState == .invalid {
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.circle.fill")
                            .font(.caption2)
                        Text("Invalid")
                            .font(.caption2.weight(.medium))
                    }
                    .foregroundStyle(.red)
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .animation(.snappy(duration: 0.2), value: urlValidationState)

            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.subheadline)
                    .foregroundStyle(isURLFieldFocused ? Color.orange : Color(.tertiaryLabel))
                    .animation(.easeInOut(duration: 0.2), value: isURLFieldFocused)

                TextField("School name or Brightspace URL...", text: $viewModel.institutionURL)
                    .font(.body)
                    .textContentType(.URL)
                    .keyboardType(.URL)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.go)
                    .onChange(of: viewModel.institutionURL) { _, newValue in
                        let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                        if trimmed.isEmpty {
                            urlValidationState = .empty
                            showSuggestions = false
                        } else {
                            showSuggestions = true
                            validateURL(trimmed)
                        }
                    }
                    .onSubmit {
                        showSuggestions = false
                        if !viewModel.institutionURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            viewModel.startWebLogin()
                        }
                    }

                if !viewModel.institutionURL.isEmpty {
                    Button {
                        viewModel.institutionURL = ""
                        urlValidationState = .empty
                        showSuggestions = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.subheadline)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 13))
            .overlay(
                RoundedRectangle(cornerRadius: 13)
                    .strokeBorder(
                        isURLFieldFocused ? Color.orange.opacity(0.5) :
                        urlValidationState == .valid ? Color.green.opacity(0.3) :
                        urlValidationState == .invalid ? Color.red.opacity(0.3) :
                        Color.clear,
                        lineWidth: 1.5
                    )
            )
            .animation(.easeInOut(duration: 0.2), value: urlValidationState)
            .animation(.easeInOut(duration: 0.2), value: isURLFieldFocused)

            if urlValidationState == .invalid {
                HStack(spacing: 4) {
                    Image(systemName: "info.circle")
                        .font(.caption2)
                    Text("Try: myschool.brightspace.com or learn.myschool.edu")
                        .font(.caption)
                }
                .foregroundStyle(.red.opacity(0.8))
                .padding(.horizontal, 4)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 16)
    }

    @ViewBuilder
    private var signInSuggestionsList: some View {
        if showSuggestions && !filteredSuggestions.isEmpty {
            VStack(spacing: 4) {
                ForEach(filteredSuggestions.prefix(5), id: \.url) { institution in
                    Button {
                        viewModel.institutionURL = institution.url
                        urlValidationState = .valid
                        showSuggestions = false
                        viewModel.saveRecentSchool(name: institution.name, url: institution.url)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "building.2")
                                .font(.caption)
                                .foregroundStyle(.orange)
                                .frame(width: 28, height: 28)
                                .background(Color.orange.opacity(0.08))
                                .clipShape(.rect(cornerRadius: 7))

                            VStack(alignment: .leading, spacing: 1) {
                                Text(institution.name)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                Text("\(institution.url) \u{00B7} \(institution.region)")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                                    .lineLimit(1)
                            }

                            Spacer()

                            Image(systemName: "arrow.up.left")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(.quaternary)
                        }
                        .padding(.vertical, 8)
                        .padding(.horizontal, 10)
                    }
                }

                if filteredSuggestions.count > 5 {
                    Button {
                        showSchoolPicker = true
                    } label: {
                        Text("View all \(filteredSuggestions.count) results")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.orange)
                            .padding(.vertical, 6)
                    }
                }

                if viewModel.institutionURL.count > 3 && filteredSuggestions.count < 3 {
                    Text("Don't see your school? Tap Continue with your URL.")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .padding(.vertical, 4)
                }
            }
            .padding(.horizontal, 16)
            .transition(.opacity)
        }
    }

    private var signInContinueButton: some View {
        Button {
            showSuggestions = false
            viewModel.startWebLogin()
        } label: {
            HStack(spacing: 8) {
                if viewModel.isSigningIn {
                    ProgressView()
                        .controlSize(.small)
                        .tint(.white)
                } else {
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.subheadline)
                }
                Text("Sign In")
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                LinearGradient(
                    colors: viewModel.institutionURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? [.gray.opacity(0.5), .gray.opacity(0.4)]
                        : [.orange, .orange.opacity(0.85)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .clipShape(.rect(cornerRadius: 14))
            .shadow(color: viewModel.institutionURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? .clear : .orange.opacity(0.15), radius: 8, y: 4)
        }
        .disabled(viewModel.institutionURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isSigningIn)
        .padding(.horizontal, 16)
        .sensoryFeedback(.impact(weight: .medium), trigger: viewModel.showWebLogin)
        .animation(.easeInOut(duration: 0.2), value: viewModel.institutionURL.isEmpty)
    }

    private var signInBrowseButton: some View {
        Button {
            showSchoolPicker = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "building.2")
                    .font(.caption)
                Text("Browse all \(commonInstitutions.count)+ schools")
                    .font(.caption.weight(.medium))
            }
            .foregroundStyle(.orange)
            .padding(.vertical, 8)
            .padding(.horizontal, 16)
            .background(Color.orange.opacity(0.06))
            .clipShape(Capsule())
        }
        .padding(.top, 4)
    }

    @ViewBuilder
    private var signInErrorSection: some View {
        if let error = viewModel.signInError {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.subheadline)
                    .foregroundStyle(.red)

                Text(error)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)

                Spacer()

                Button {
                    viewModel.signInError = nil
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(12)
            .background(Color.red.opacity(0.06))
            .clipShape(.rect(cornerRadius: 12))
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    @ViewBuilder
    private var signInFooterSection: some View {
        if !showSuggestions {
            VStack(spacing: 20) {
                VStack(spacing: 0) {
                    signInInfoRow(icon: "person.badge.shield.checkmark.fill", title: "SSO supported", subtitle: "Microsoft, Google, Okta, Duo & more", color: .green)
                    Divider().padding(.leading, 52)
                    signInInfoRow(icon: "arrow.triangle.2.circlepath", title: "Auto-sync", subtitle: "Courses, grades, deadlines & news", color: .blue)
                    Divider().padding(.leading, 52)
                    signInInfoRow(icon: "lock.shield.fill", title: "Secure", subtitle: "Credentials stay with your school", color: .purple)
                }
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 14))
                .padding(.horizontal, 16)

                Button {
                    viewModel.showAdvancedSetup = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "gearshape")
                            .font(.caption2)
                        Text("Advanced Setup (OAuth2)")
                            .font(.caption)
                    }
                    .foregroundStyle(.tertiary)
                }
            }
            .padding(.top, 24)
        }
    }

    private func signInInfoRow(icon: String, title: String, subtitle: String, color: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(color)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private func detectClipboardURL() {
        guard let pasteString = UIPasteboard.general.string else { return }
        let trimmed = pasteString.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let brightspaceIndicators = ["brightspace", "d2l", ".brightspace.com", "/d2l/", "desire2learn", "learn.", "lms.", "eclass."]
        let looksLikeBSURL = brightspaceIndicators.contains(where: { trimmed.contains($0) })
        let looksLikeURL = trimmed.contains(".") && !trimmed.contains(" ") && trimmed.count > 6
        if looksLikeBSURL && looksLikeURL {
            if let normalized = BrightspaceService.normalizeInstitutionURL(pasteString) {
                var cleaned = normalized
                if cleaned.hasPrefix("https://") { cleaned = String(cleaned.dropFirst(8)) }
                if cleaned.hasPrefix("http://") { cleaned = String(cleaned.dropFirst(7)) }
                if cleaned != viewModel.institutionURL {
                    clipboardURL = cleaned
                }
            }
        }
    }

    private func validateURL(_ url: String) {
        var cleaned = url
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
            .replacingOccurrences(of: "www.", with: "")
        if let qIdx = cleaned.firstIndex(of: "?") { cleaned = String(cleaned[..<qIdx]) }
        if let hIdx = cleaned.firstIndex(of: "#") { cleaned = String(cleaned[..<hIdx]) }

        let matchesKnownSchool = !commonInstitutions.filter {
            $0.name.localizedStandardContains(url) || $0.url.localizedStandardContains(url)
        }.isEmpty

        if matchesKnownSchool {
            let exactMatch = commonInstitutions.contains { $0.url.lowercased() == cleaned.lowercased() }
            urlValidationState = exactMatch ? .valid : .typing
            return
        }

        if cleaned.count < 4 {
            urlValidationState = .typing
            return
        }

        let hostPart: String
        if let slashIdx = cleaned.firstIndex(of: "/") {
            hostPart = String(cleaned[..<slashIdx])
        } else {
            hostPart = cleaned
        }

        let hasValidDomain = hostPart.contains(".") && !hostPart.hasSuffix(".") && !hostPart.hasPrefix(".")
        let hasNoSpaces = !hostPart.contains(" ")
        let parts = hostPart.split(separator: ".")
        let hasValidTLD = parts.count >= 2 && (parts.last?.count ?? 0) >= 2

        if hasValidDomain && hasNoSpaces && hasValidTLD {
            urlValidationState = .valid
        } else if hostPart.contains(" ") || cleaned.count > 6 {
            urlValidationState = cleaned.contains(".") ? .valid : .typing
        } else {
            urlValidationState = .typing
        }
    }

    private func featureChip(icon: String, title: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
                .frame(width: 28, height: 28)
                .background(color.opacity(0.1))
                .clipShape(.rect(cornerRadius: 7))
            Text(title)
                .font(.caption.weight(.semibold))
            Spacer()
        }
        .padding(10)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
    }

    private func signInStep(number: Int, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.caption2.bold())
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(Color.orange.gradient)
                .clipShape(Circle())

            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer()
        }
    }

    private func featureRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(.orange)
                .frame(width: 36, height: 36)
                .background(Color.orange.opacity(0.12))
                .clipShape(.rect(cornerRadius: 9))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    // MARK: - Connected View

    private var connectedView: some View {
        ScrollView {
            VStack(spacing: 16) {
                profileHeader

                if viewModel.isSyncing {
                    syncingBanner
                }

                if !viewModel.gradeChanges.isEmpty && !viewModel.isSyncing {
                    gradeChangesBanner
                }

                if let error = viewModel.errorMessage, !viewModel.isSyncing {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.red)
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                        Spacer()
                        Button {
                            Task { await viewModel.loadInitialData() }
                        } label: {
                            Text("Retry")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.orange)
                        }
                    }
                    .padding(12)
                    .background(Color.red.opacity(0.06))
                    .clipShape(.rect(cornerRadius: 12))
                }

                if viewModel.failedCourseLoads > 0 && !viewModel.isSyncing && viewModel.errorMessage == nil {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.circle")
                            .font(.caption)
                            .foregroundStyle(.yellow)
                        Text("Some data failed to load. Pull to refresh.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .padding(10)
                    .background(Color.yellow.opacity(0.06))
                    .clipShape(.rect(cornerRadius: 10))
                }

                tabBar

                switch viewModel.selectedTab {
                case .dashboard:
                    dashboardSection
                case .courses:
                    coursesSection
                case .upcoming:
                    upcomingSection
                case .grades:
                    gradesSection
                case .calendar:
                    calendarSection
                case .news:
                    newsSection
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 32)
        }
        .background(Color(.systemGroupedBackground))
        .refreshable {
            await viewModel.loadInitialData()
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        Task { await viewModel.loadInitialData() }
                    } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                    Button {
                        viewModel.showSetupSheet = true
                    } label: {
                        Label("Settings", systemImage: "gear")
                    }
                    Button(role: .destructive) {
                        viewModel.signOut()
                    } label: {
                        Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
    }

    // MARK: - Syncing Banner

    private var syncingBanner: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(Color.orange.opacity(0.2), lineWidth: 3)
                    .frame(width: 32, height: 32)
                Circle()
                    .trim(from: 0, to: viewModel.syncProgress)
                    .stroke(Color.orange, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .frame(width: 32, height: 32)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.3), value: viewModel.syncProgress)
                if viewModel.syncProgress > 0 && viewModel.syncProgress < 1 {
                    Text("\(Int(viewModel.syncProgress * 100))")
                        .font(.system(size: 8, weight: .heavy).monospacedDigit())
                        .foregroundStyle(.orange)
                } else {
                    ProgressView()
                        .controlSize(.mini)
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("Syncing your courses...")
                    .font(.caption.weight(.semibold))
                Text("\(viewModel.activeCourses.count) courses")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.orange.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color.orange.opacity(0.15), lineWidth: 1)
                )
        )
    }

    // MARK: - Profile Header

    private var profileHeader: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(colors: [.orange, .red.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .frame(width: 56, height: 56)
                        .shadow(color: .orange.opacity(0.3), radius: 8, y: 4)

                    Text(profileInitials)
                        .font(.system(size: 19, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(greetingText)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.orange)
                    Text(viewModel.userProfile?.displayName ?? "Student")
                        .font(.title3.bold())
                    if let url = viewModel.institutionURL.isEmpty ? nil : viewModel.institutionURL {
                        Text(url)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                            .lineLimit(1)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 6) {
                    if let syncLabel = viewModel.lastSyncedLabel {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(.green)
                                .frame(width: 5, height: 5)
                            Text(syncLabel)
                                .font(.system(size: 10))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.green.opacity(0.08))
                        .clipShape(Capsule())
                    }
                }
            }
            .padding(16)

            if !viewModel.activeCourses.isEmpty {
                Divider().padding(.horizontal, 16)

                HStack(spacing: 0) {
                    profileQuickStat(value: "\(viewModel.activeCourses.count)", label: "Courses", icon: "book.fill", color: .blue)
                    profileQuickStat(value: "\(viewModel.totalUpcomingCount)", label: "Upcoming", icon: "clock.fill", color: .orange)
                    profileQuickStat(value: "\(viewModel.totalOverdueCount)", label: "Overdue", icon: "exclamationmark.circle.fill", color: viewModel.totalOverdueCount > 0 ? .red : .green)
                    if let gpa = viewModel.overallGPA {
                        profileQuickStat(value: "\(Int(gpa))%", label: "Average", icon: "chart.bar.fill", color: gpa >= 80 ? .green : gpa >= 60 ? .orange : .red)
                    } else {
                        profileQuickStat(value: "—", label: "Average", icon: "chart.bar.fill", color: .secondary)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 10)
            }
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private func profileQuickStat(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10))
                .foregroundStyle(color)
            Text(value)
                .font(.subheadline.bold().monospacedDigit())
                .foregroundStyle(color == .secondary ? .primary : color)
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
    }

    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Good morning" }
        if hour < 17 { return "Good afternoon" }
        return "Good evening"
    }

    private var profileInitials: String {
        let name = viewModel.userProfile?.displayName ?? "S"
        let parts = name.split(separator: " ")
        if parts.count >= 2 {
            return "\(parts[0].prefix(1))\(parts[1].prefix(1))".uppercased()
        }
        return String(name.prefix(2)).uppercased()
    }

    // MARK: - Tab Bar

    private var tabBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 3) {
                ForEach(BrightspaceViewModel.BrightspaceTab.allCases, id: \.self) { tab in
                    let isSelected = viewModel.selectedTab == tab
                    let badgeCount = tabBadge(for: tab)
                    Button {
                        withAnimation(.snappy(duration: 0.25)) { viewModel.selectedTab = tab }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: tabIcon(for: tab))
                                .font(.system(size: 11, weight: .semibold))
                                .symbolEffect(.bounce, value: isSelected)
                            Text(tab.rawValue)
                                .font(.system(size: 12, weight: .semibold))
                            if badgeCount > 0 {
                                Text("\(badgeCount)")
                                    .font(.system(size: 8, weight: .heavy))
                                    .foregroundStyle(isSelected ? .orange : .white)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(isSelected ? .white.opacity(0.9) : Color.red)
                                    .clipShape(Capsule())
                            }
                        }
                        .foregroundStyle(isSelected ? .white : .secondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            isSelected ?
                            AnyShapeStyle(LinearGradient(colors: [.orange, .orange.opacity(0.85)], startPoint: .topLeading, endPoint: .bottomTrailing)) :
                            AnyShapeStyle(Color.clear)
                        )
                        .clipShape(.rect(cornerRadius: 11))
                    }
                }
            }
            .padding(4)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 15))
        }
        .contentMargins(.horizontal, 0)
        .sensoryFeedback(.selection, trigger: viewModel.selectedTab)
    }

    private func tabBadge(for tab: BrightspaceViewModel.BrightspaceTab) -> Int {
        switch tab {
        case .upcoming: return viewModel.totalOverdueCount
        case .grades: return viewModel.newGradeCount
        case .news: return viewModel.unreadNewsCount
        default: return 0
        }
    }

    private func tabIcon(for tab: BrightspaceViewModel.BrightspaceTab) -> String {
        switch tab {
        case .dashboard: return "square.grid.2x2.fill"
        case .courses: return "book.fill"
        case .upcoming: return "clock.fill"
        case .grades: return "chart.bar.fill"
        case .calendar: return "calendar"
        case .news: return "megaphone.fill"
        }
    }

    // MARK: - Grade Changes Banner

    private var gradeChangesBanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(Color.green.opacity(0.12))
                        .frame(width: 36, height: 36)
                    Image(systemName: "bell.badge.fill")
                        .font(.body)
                        .foregroundStyle(.green)
                        .symbolEffect(.bounce, value: viewModel.gradeChanges.count)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.newGradeCount > 0 ? "\(viewModel.newGradeCount) New Grade\(viewModel.newGradeCount == 1 ? "" : "s") Posted" : "Grade Updates")
                        .font(.subheadline.weight(.bold))
                    Text("Since your last sync")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    viewModel.clearGradeChanges()
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.tertiary)
                        .padding(6)
                        .background(Color(.tertiarySystemGroupedBackground))
                        .clipShape(Circle())
                }
            }

            ForEach(Array(viewModel.gradeChanges.prefix(3).enumerated()), id: \.offset) { _, change in
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.green)
                        .frame(width: 3, height: 32)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(change.itemName)
                            .font(.caption.weight(.medium))
                            .lineLimit(1)
                        Text(change.courseName)
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Spacer()

                    if let oldPct = change.oldPct {
                        HStack(spacing: 4) {
                            Text("\(Int(oldPct))%")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .strikethrough()
                            Image(systemName: "arrow.right")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(.tertiary)
                            Text("\(Int(change.newPct))%")
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(change.newPct >= 80 ? .green : change.newPct >= 60 ? .orange : .red)
                        }
                    } else {
                        HStack(spacing: 3) {
                            Text("NEW")
                                .font(.system(size: 8, weight: .heavy))
                                .foregroundStyle(.green)
                            Text("\(Int(change.newPct))%")
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(change.newPct >= 80 ? .green : change.newPct >= 60 ? .orange : .red)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.green.opacity(0.08))
                        .clipShape(Capsule())
                    }
                }
            }

            if viewModel.gradeChanges.count > 3 {
                Button {
                    withAnimation(.snappy) { viewModel.selectedTab = .grades }
                } label: {
                    Text("+ \(viewModel.gradeChanges.count - 3) more")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.green)
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color.green.opacity(0.2), lineWidth: 1)
                )
        )
        .transition(.move(edge: .top).combined(with: .opacity))
        .sensoryFeedback(.success, trigger: viewModel.gradeChanges.count)
    }

    // MARK: - Dashboard

    @ViewBuilder
    private var dashboardSection: some View {
        VStack(spacing: 14) {
            if let focus = viewModel.focusNowItem {
                focusNowCard(folder: focus.folder, courseName: focus.courseName, reason: focus.reason, urgencyLevel: focus.urgencyLevel)
                    .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .opacity))
            } else if let next = viewModel.nextDeadline {
                nextDeadlineBanner(folder: next.folder, courseName: next.courseName, timeRemaining: next.timeRemaining)
            }

            if !viewModel.activeCourses.isEmpty {
                streakAndCompletionBar
            }

            let priorityItems = viewModel.studyPriorityList
            if !priorityItems.isEmpty {
                studyPriorityCard(priorityItems)
            }

            if !viewModel.activeCourses.isEmpty {
                semesterAtAGlanceCard
            }

            if !viewModel.activeCourses.isEmpty {
                quickActionsRow
            }

            if !viewModel.activeCourses.isEmpty {
                workloadCard
            }

            weeklyTimeline

            let overdue = viewModel.overdueAssignments()
            if !overdue.isEmpty {
                overdueSection(overdue)
            }

            let todayEvents = viewModel.todayEvents
            if !todayEvents.isEmpty {
                todayScheduleSection(todayEvents)
            }

            let upcomingQuizzes = viewModel.upcomingQuizzes
            if !upcomingQuizzes.isEmpty {
                upcomingQuizzesCard(upcomingQuizzes)
            }

            if !viewModel.coursesNeedingAttention.isEmpty {
                gradeGoalsCard
            }

            if let gpa = viewModel.overallGPA {
                gradeSnapshotCard(gpa)
            }

            let upcoming = viewModel.upcomingAssignments()
            if !upcoming.isEmpty {
                comingUpSection(upcoming)
            }

            let recentNews = viewModel.sortedNewsItems
            if !recentNews.isEmpty {
                recentAnnouncementsCard(recentNews)
            }

            if viewModel.totalDiscussionForums > 0 {
                discussionHighlightCard
            }

            if !viewModel.courseCompletionStats.isEmpty {
                courseProgressSection
            }

            studyInsightsCard
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.4).delay(0.1)) { animateDashboard = true }
            viewModel.recordStudyActivity()
        }
    }

    // MARK: - Streak & Completion Bar

    private var streakAndCompletionBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(viewModel.studyStreak > 0 ? Color.orange.opacity(0.12) : Color(.tertiarySystemGroupedBackground))
                        .frame(width: 40, height: 40)
                    Image(systemName: viewModel.studyStreak > 0 ? "flame.fill" : "flame")
                        .font(.body)
                        .foregroundStyle(viewModel.studyStreak > 0 ? .orange : .secondary)
                        .symbolEffect(.bounce, value: viewModel.studyStreak)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(viewModel.studyStreak)")
                        .font(.title3.bold().monospacedDigit())
                        .foregroundStyle(viewModel.studyStreak > 0 ? .orange : .secondary)
                    Text("day streak")
                        .font(.system(size: 9))
                        .foregroundStyle(.tertiary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider().frame(height: 30)

            HStack(spacing: 8) {
                let rate = viewModel.completionRate
                ZStack {
                    Circle()
                        .stroke(Color(.tertiarySystemGroupedBackground), lineWidth: 3)
                        .frame(width: 40, height: 40)
                    Circle()
                        .trim(from: 0, to: rate / 100)
                        .stroke(rate >= 80 ? Color.green : rate >= 50 ? Color.blue : Color.orange, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .frame(width: 40, height: 40)
                        .rotationEffect(.degrees(-90))
                    Text("\(Int(rate))%")
                        .font(.system(size: 9, weight: .bold).monospacedDigit())
                        .foregroundStyle(rate >= 80 ? .green : rate >= 50 ? .blue : .orange)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Completed")
                        .font(.caption.weight(.semibold))
                    Text("\(viewModel.completedAssignmentIds.count) of \(viewModel.totalAssignments)")
                        .font(.system(size: 9))
                        .foregroundStyle(.tertiary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    // MARK: - Study Priority Card

    private func studyPriorityCard(_ items: [BrightspaceViewModel.StudyPriorityItem]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "list.bullet.clipboard.fill")
                    .font(.caption)
                    .foregroundStyle(.purple)
                Text("Study Priority")
                    .font(.subheadline.bold())
                Spacer()
                Text("\(items.count) items")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            ForEach(items.prefix(5)) { item in
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(item.color.opacity(0.1))
                            .frame(width: 34, height: 34)
                        Image(systemName: item.icon)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(item.color)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.itemName)
                            .font(.caption.weight(.medium))
                            .lineLimit(1)
                        HStack(spacing: 4) {
                            Text(item.courseName)
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(item.reason)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(item.color)
                        if let due = item.dueDate {
                            let remaining = due.timeIntervalSince(Date())
                            let hours = Int(remaining / 3600)
                            if remaining < 0 {
                                Text("LATE")
                                    .font(.system(size: 8, weight: .heavy))
                                    .foregroundStyle(.red)
                            } else if hours < 24 {
                                Text(hours < 1 ? "<1h" : "\(hours)h left")
                                    .font(.system(size: 8, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("\(hours / 24)d left")
                                    .font(.system(size: 8, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    if let folderId = item.folderId {
                        Button {
                            if viewModel.isAssignmentCompleted(folderId) {
                                viewModel.unmarkAssignmentCompleted(folderId)
                            } else {
                                viewModel.markAssignmentCompleted(folderId)
                            }
                        } label: {
                            Image(systemName: viewModel.isAssignmentCompleted(folderId) ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(viewModel.isAssignmentCompleted(folderId) ? .green : Color(.tertiaryLabel))
                        }
                        .sensoryFeedback(.impact(weight: .light), trigger: viewModel.isAssignmentCompleted(folderId))
                    }
                }
            }

            if items.count > 5 {
                Button {
                    withAnimation(.snappy) { viewModel.selectedTab = .upcoming }
                } label: {
                    Text("View all \(items.count) items")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.purple)
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(
                            LinearGradient(
                                colors: [.purple.opacity(0.2), .indigo.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        )
    }

    // MARK: - Quick Actions Row

    private var quickActionsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                quickActionButton(
                    icon: "calculator",
                    label: "GPA Calc",
                    color: .indigo
                ) {
                    showGPASheet = true
                }

                if viewModel.totalOverdueCount > 0 {
                    quickActionButton(
                        icon: "exclamationmark.triangle.fill",
                        label: "\(viewModel.totalOverdueCount) Overdue",
                        color: .red
                    ) {
                        withAnimation(.snappy) { viewModel.selectedTab = .upcoming; viewModel.upcomingFilter = .overdue }
                    }
                }

                if viewModel.dueTodayCount > 0 {
                    quickActionButton(
                        icon: "flame.fill",
                        label: "\(viewModel.dueTodayCount) Today",
                        color: .orange
                    ) {
                        withAnimation(.snappy) { viewModel.selectedTab = .upcoming; viewModel.upcomingFilter = .dueToday }
                    }
                }

                quickActionButton(
                    icon: "arrow.clockwise",
                    label: "Refresh",
                    color: .blue
                ) {
                    Task { await viewModel.loadInitialData() }
                }

                if let baseURL = BrightspaceService.shared.institutionBaseURL,
                   let url = URL(string: "\(baseURL)/d2l/home") {
                    Link(destination: url) {
                        HStack(spacing: 6) {
                            Image(systemName: "safari")
                                .font(.system(size: 14, weight: .semibold))
                            Text("Open in Browser")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(.teal)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color.teal.opacity(0.1))
                        .clipShape(Capsule())
                    }
                }
            }
        }
        .contentMargins(.horizontal, 0)
        .sheet(isPresented: $showGPASheet) {
            BSGPACalculatorView(viewModel: viewModel)
        }
        .sheet(isPresented: $showBSSubmissionSheet) {
            if let target = submissionTarget {
                BrightspaceSubmissionView(
                    orgUnitId: target.orgUnitId,
                    folderId: target.folder.id,
                    folderName: target.folder.name,
                    courseName: target.courseName,
                    dueDate: target.folder.formattedDueDate,
                    instructions: target.folder.instructions?.text,
                    viewModel: viewModel
                )
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
            }
        }
    }

    private func quickActionButton(icon: String, label: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                Text(label)
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(color)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(color.opacity(0.1))
            .clipShape(Capsule())
        }
        .sensoryFeedback(.impact(weight: .light), trigger: label)
    }

    // MARK: - Semester At A Glance

    private var semesterAtAGlanceCard: some View {
        VStack(spacing: 14) {
            HStack(spacing: 6) {
                Image(systemName: "graduationcap.fill")
                    .font(.caption)
                    .foregroundStyle(.indigo)
                Text("Semester Overview")
                    .font(.subheadline.bold())
                Spacer()
                if let gpa = viewModel.estimatedSemesterGPA {
                    Text(String(format: "%.2f GPA", gpa))
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(gpa >= 3.5 ? .green : gpa >= 2.5 ? .blue : .orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background((gpa >= 3.5 ? Color.green : gpa >= 2.5 ? Color.blue : Color.orange).opacity(0.1))
                        .clipShape(Capsule())
                }
            }

            HStack(spacing: 0) {
                semesterStatPill(
                    value: "\(viewModel.activeCourses.count)",
                    label: "Courses",
                    icon: "book.closed.fill",
                    color: .blue
                )
                semesterStatPill(
                    value: "\(viewModel.totalGradedItems)",
                    label: "Graded",
                    icon: "checkmark.circle.fill",
                    color: .green
                )
                semesterStatPill(
                    value: "\(viewModel.thisWeekAssignmentCount)",
                    label: "This Week",
                    icon: "calendar.badge.clock",
                    color: .orange
                )
                semesterStatPill(
                    value: "\(viewModel.totalNewsCount)",
                    label: "News",
                    icon: "megaphone.fill",
                    color: .teal
                )
                if viewModel.totalQuizCount > 0 {
                    semesterStatPill(
                        value: "\(viewModel.upcomingQuizCount)",
                        label: "Quizzes",
                        icon: "questionmark.circle.fill",
                        color: .pink
                    )
                }
            }

            let coursesWithGrades = viewModel.activeCourses.compactMap { enrollment -> (name: String, avg: Double, color: Color)? in
                guard let avg = viewModel.courseGradeAverage(for: enrollment.orgUnit.id) else { return nil }
                let colors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]
                let color = colors[abs(enrollment.orgUnit.id.hashValue) % colors.count]
                let shortName = enrollment.orgUnit.name.count > 20 ? String(enrollment.orgUnit.name.prefix(18)) + "…" : enrollment.orgUnit.name
                return (name: shortName, avg: avg, color: color)
            }
            if !coursesWithGrades.isEmpty {
                VStack(spacing: 6) {
                    ForEach(Array(coursesWithGrades.enumerated()), id: \.offset) { _, course in
                        HStack(spacing: 10) {
                            Text(course.name)
                                .font(.system(size: 11, weight: .medium))
                                .lineLimit(1)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(Color(.tertiarySystemGroupedBackground))
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(course.color.opacity(0.7))
                                        .frame(width: geo.size.width * min(course.avg / 100, 1.0))
                                }
                            }
                            .frame(width: 80, height: 6)

                            Text("\(Int(course.avg))%")
                                .font(.system(size: 11, weight: .bold).monospacedDigit())
                                .foregroundStyle(course.avg >= 80 ? .green : course.avg >= 60 ? .orange : .red)
                                .frame(width: 32, alignment: .trailing)
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(
                            LinearGradient(
                                colors: [.indigo.opacity(0.15), .purple.opacity(0.08)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        )
    }

    private func semesterStatPill(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 5) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.1))
                    .frame(width: 32, height: 32)
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(color)
            }
            Text(value)
                .font(.subheadline.bold().monospacedDigit())
                .foregroundStyle(value == "0" ? .tertiary : .primary)
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Workload Card

    @ViewBuilder
    private var workloadCard: some View {
        let level = viewModel.workloadScore
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(level.color.opacity(0.12))
                    .frame(width: 44, height: 44)
                Image(systemName: level.icon)
                    .font(.title3)
                    .foregroundStyle(level.color)
                    .symbolEffect(.bounce, value: level.rawValue)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text("Workload")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(level.rawValue)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(level.color)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(level.color.opacity(0.1))
                        .clipShape(Capsule())
                }
                Text(level.suggestion)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(level.color.opacity(0.15), lineWidth: 1)
                )
        )
    }

    // MARK: - Focus Now Card

    private func focusNowCard(folder: BSDropboxFolder, courseName: String, reason: String, urgencyLevel: Int) -> some View {
        let bgGradient: [Color] = urgencyLevel >= 3 ? [.red.opacity(0.12), .red.opacity(0.05)] : urgencyLevel >= 2 ? [.orange.opacity(0.12), .orange.opacity(0.05)] : [.yellow.opacity(0.12), .yellow.opacity(0.05)]
        let accentColor: Color = urgencyLevel >= 3 ? .red : urgencyLevel >= 2 ? .orange : .yellow

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "target")
                    .font(.caption.bold())
                    .foregroundStyle(accentColor)
                    .symbolEffect(.pulse, options: .repeating.speed(0.5))
                Text("FOCUS NOW")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundStyle(accentColor)
                    .tracking(0.5)
                Spacer()
                Text(reason)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(accentColor.opacity(0.8))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(accentColor.opacity(0.1))
                    .clipShape(Capsule())
            }

            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(folder.name)
                        .font(.subheadline.weight(.bold))
                        .lineLimit(2)
                    Text(courseName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                if let due = folder.dueAsDate {
                    let remaining = due.timeIntervalSince(Date())
                    let hours = Int(remaining / 3600)
                    VStack(spacing: 2) {
                        if remaining < 0 {
                            Text("LATE")
                                .font(.system(size: 11, weight: .heavy))
                                .foregroundStyle(.red)
                        } else if hours < 1 {
                            Text("\(max(1, Int(remaining / 60)))m")
                                .font(.title3.bold().monospacedDigit())
                                .foregroundStyle(accentColor)
                        } else if hours < 24 {
                            Text("\(hours)h")
                                .font(.title3.bold().monospacedDigit())
                                .foregroundStyle(accentColor)
                        } else {
                            Text("\(hours / 24)d")
                                .font(.title3.bold().monospacedDigit())
                                .foregroundStyle(accentColor)
                        }
                        Text("remaining")
                            .font(.system(size: 8))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(LinearGradient(colors: bgGradient, startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(accentColor.opacity(0.25), lineWidth: 1)
                )
        )
    }

    // MARK: - Grade Snapshot Card

    private func gradeSnapshotCard(_ gpa: Double) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 6) {
                Image(systemName: "chart.bar.fill")
                    .font(.caption)
                    .foregroundStyle(.blue)
                Text("Grade Snapshot")
                    .font(.subheadline.bold())
                Spacer()
                Button {
                    showGPASheet = true
                } label: {
                    HStack(spacing: 3) {
                        Text("GPA Calculator")
                            .font(.system(size: 10, weight: .semibold))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 8, weight: .bold))
                    }
                    .foregroundStyle(.blue)
                }
            }

            HStack(spacing: 20) {
                ZStack {
                    Circle()
                        .stroke(Color(.tertiarySystemGroupedBackground), lineWidth: 6)
                    Circle()
                        .trim(from: 0, to: animateDashboard ? gpa / 100 : 0)
                        .stroke(
                            gpa >= 80 ? Color.green : gpa >= 60 ? Color.orange : Color.red,
                            style: StrokeStyle(lineWidth: 6, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(duration: 0.8, bounce: 0.2), value: animateDashboard)
                    VStack(spacing: 0) {
                        Text("\(Int(gpa))%")
                            .font(.system(size: 18, weight: .bold, design: .rounded).monospacedDigit())
                        Text("avg")
                            .font(.system(size: 8))
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 64, height: 64)

                if let semGPA = viewModel.estimatedSemesterGPA {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text(String(format: "%.2f", semGPA))
                                .font(.system(size: 20, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(semGPA >= 3.5 ? .green : semGPA >= 2.5 ? .orange : .red)
                            Text("GPA")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }

                        HStack(spacing: 8) {
                            if let high = viewModel.highestGradeCourse {
                                HStack(spacing: 2) {
                                    Image(systemName: "arrow.up")
                                        .font(.system(size: 8, weight: .bold))
                                    Text("\(Int(high.grade))%")
                                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                                }
                                .foregroundStyle(.green)
                            }
                            if let low = viewModel.lowestGradeCourse {
                                HStack(spacing: 2) {
                                    Image(systemName: "arrow.down")
                                        .font(.system(size: 8, weight: .bold))
                                    Text("\(Int(low.grade))%")
                                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                                }
                                .foregroundStyle(.red)
                            }
                        }
                    }
                }

                Spacer()
            }

            let courseGrades = viewModel.activeCourses.compactMap { enrollment -> BSCourseGradeBar? in
                guard let avg = viewModel.courseGradeAverage(for: enrollment.orgUnit.id) else { return nil }
                return BSCourseGradeBar(name: enrollment.orgUnit.name, percentage: avg, orgId: enrollment.orgUnit.id)
            }
            if courseGrades.count >= 2 {
                Chart(courseGrades) { item in
                    BarMark(
                        x: .value("Grade", item.percentage),
                        y: .value("Course", item.shortName)
                    )
                    .foregroundStyle(item.percentage >= 80 ? Color.green : item.percentage >= 60 ? Color.orange : Color.red)
                    .clipShape(.rect(cornerRadius: 4))
                    .annotation(position: .trailing, spacing: 4) {
                        Text("\(Int(item.percentage))%")
                            .font(.system(size: 9, weight: .bold).monospacedDigit())
                            .foregroundStyle(item.percentage >= 80 ? .green : item.percentage >= 60 ? .orange : .red)
                    }
                }
                .chartXScale(domain: 0...100)
                .chartXAxis(.hidden)
                .chartYAxis {
                    AxisMarks { _ in
                        AxisValueLabel()
                            .font(.system(size: 9))
                    }
                }
                .frame(height: CGFloat(courseGrades.count) * 28 + 16)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private func letterColor(_ letter: String) -> Color {
        switch letter {
        case "A": return .green
        case "B": return .blue
        case "C": return .orange
        case "D": return .red
        case "F": return .red
        default: return .secondary
        }
    }

    // MARK: - Next Deadline Banner

    private func nextDeadlineBanner(folder: BSDropboxFolder, courseName: String, timeRemaining: String) -> some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: "flame.fill")
                    .font(.title3)
                    .foregroundStyle(.orange)
                    .symbolEffect(.pulse, options: .repeating.speed(0.5))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Next Deadline")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.orange)
                Text(folder.name)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text(courseName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            VStack(spacing: 2) {
                Text(timeRemaining)
                    .font(.caption.bold().monospacedDigit())
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.orange.opacity(0.1))
                    .clipShape(Capsule())
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(Color.orange.opacity(0.2), lineWidth: 1)
                )
        )
    }

    // MARK: - Weekly Timeline

    private var weeklyTimeline: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "calendar.badge.clock")
                    .font(.caption)
                    .foregroundStyle(.blue)
                Text("This Week")
                    .font(.subheadline.bold())
                Spacer()
                if viewModel.thisWeekAssignmentCount > 0 {
                    Text("\(viewModel.thisWeekAssignmentCount) due")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.blue)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.1))
                        .clipShape(Capsule())
                }
            }

            HStack(spacing: 0) {
                ForEach(viewModel.weeklyDeadlineTimeline, id: \.date) { day in
                    VStack(spacing: 8) {
                        Text(day.dayLabel)
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(day.isToday ? .orange : .secondary)

                        ZStack {
                            Circle()
                                .fill(day.isToday ? Color.orange : day.assignments.isEmpty ? Color(.tertiarySystemGroupedBackground) : Color.blue.opacity(0.15))
                                .frame(width: 34, height: 34)

                            if day.assignments.isEmpty {
                                Text(day.dayNumber)
                                    .font(.caption.weight(day.isToday ? .bold : .medium).monospacedDigit())
                                    .foregroundStyle(day.isToday ? .white : .secondary)
                            } else {
                                Text("\(day.assignments.count)")
                                    .font(.caption.bold().monospacedDigit())
                                    .foregroundStyle(day.isToday ? .white : .blue)
                            }
                        }

                        RoundedRectangle(cornerRadius: 2)
                            .fill(day.assignments.isEmpty ? Color.clear : (day.isToday ? Color.orange : Color.blue.opacity(0.5)))
                            .frame(width: 4, height: day.assignments.isEmpty ? 0 : min(CGFloat(day.assignments.count) * 6, 18))
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    // MARK: - Quick Stats (removed - now in profile header)

    // MARK: - Overdue Section

    private func overdueSection(_ overdue: [(enrollment: BSMyEnrollment, folder: BSDropboxFolder)]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.red)
                Text("Needs Attention")
                    .font(.subheadline.bold())
                    .foregroundStyle(.red)
                Spacer()
                Text("\(overdue.count)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.red)
            }

            ForEach(overdue.prefix(3), id: \.folder.id) { item in
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.red)
                        .frame(width: 3, height: 36)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.folder.name)
                            .font(.caption.weight(.medium))
                            .lineLimit(1)
                        Text(item.enrollment.orgUnit.name)
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Spacer()

                    Text("OVERDUE")
                        .font(.system(size: 8, weight: .heavy))
                        .foregroundStyle(.red)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.red.opacity(0.08))
                        .clipShape(Capsule())
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color.red.opacity(0.15), lineWidth: 1)
                )
        )
    }

    // MARK: - Today's Schedule

    private func todayScheduleSection(_ todayEvents: [(enrollment: BSMyEnrollment, event: BSCalendarEvent)]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "calendar.circle.fill")
                    .font(.subheadline)
                    .foregroundStyle(.purple)
                Text("Today's Schedule")
                    .font(.subheadline.bold())
                Spacer()
                Text("\(todayEvents.count)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.purple)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.purple.opacity(0.1))
                    .clipShape(Capsule())
            }

            ForEach(todayEvents.prefix(4), id: \.event.id) { item in
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.purple.opacity(0.6))
                        .frame(width: 3, height: 36)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.event.title ?? "Event")
                            .font(.caption.weight(.medium))
                            .lineLimit(1)
                        HStack(spacing: 4) {
                            Text(item.enrollment.orgUnit.name)
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                            if let time = item.event.formattedStart {
                                Text("· \(time)")
                                    .font(.system(size: 10))
                                    .foregroundStyle(.purple)
                            }
                        }
                    }
                    Spacer()
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    // MARK: - Coming Up

    private func comingUpSection(_ upcoming: [(enrollment: BSMyEnrollment, folder: BSDropboxFolder)]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "clock.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
                Text("Coming Up Next")
                    .font(.subheadline.bold())
                Spacer()
                Text("\(upcoming.count) total")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            ForEach(upcoming.prefix(5), id: \.folder.id) { item in
                HStack(spacing: 10) {
                    let urgency = dashboardUrgency(item.folder)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(urgencyColor(urgency))
                        .frame(width: 3, height: 44)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.folder.name)
                            .font(.caption.weight(.medium))
                            .lineLimit(1)
                        HStack(spacing: 6) {
                            Text(item.enrollment.orgUnit.name)
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                            if let due = item.folder.formattedDueDate {
                                Text("·")
                                    .font(.system(size: 10))
                                    .foregroundStyle(.tertiary)
                                Text(due)
                                    .font(.system(size: 10))
                                    .foregroundStyle(urgencyColor(urgency))
                            }
                        }
                    }

                    Spacer()

                    if let due = item.folder.dueAsDate {
                        let remaining = due.timeIntervalSince(Date())
                        let hours = Int(remaining / 3600)
                        if hours <= 24 {
                            Text(hours < 1 ? "<1h" : "\(hours)h")
                                .font(.system(size: 10, weight: .heavy).monospacedDigit())
                                .foregroundStyle(.orange)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.orange.opacity(0.08))
                                .clipShape(Capsule())
                        } else if hours <= 72 {
                            Text("\(hours / 24)d")
                                .font(.system(size: 10, weight: .heavy).monospacedDigit())
                                .foregroundStyle(.yellow.opacity(0.8))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.yellow.opacity(0.08))
                                .clipShape(Capsule())
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }



    // MARK: - Recent Announcements

    private func recentAnnouncementsCard(_ recentNews: [(enrollment: BSMyEnrollment, news: BSNewsItem)]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "megaphone.fill")
                    .font(.caption)
                    .foregroundStyle(.teal)
                Text("Recent Announcements")
                    .font(.subheadline.bold())
                Spacer()
            }

            ForEach(recentNews.prefix(3), id: \.news.id) { item in
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        if let title = item.news.title {
                            Text(title)
                                .font(.caption.weight(.medium))
                                .lineLimit(1)
                        }
                        HStack(spacing: 4) {
                            Text(item.enrollment.orgUnit.name)
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                            if let date = item.news.formattedDate {
                                Text("· \(date)")
                                    .font(.system(size: 10))
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    }
                    Spacer()

                    let isRecent = isRecentNews(item.news)
                    if isRecent {
                        Text("NEW")
                            .font(.system(size: 7, weight: .heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color.teal)
                            .clipShape(Capsule())
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    // MARK: - Course Progress

    private var courseProgressSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "chart.pie.fill")
                    .font(.caption)
                    .foregroundStyle(.indigo)
                Text("Course Progress")
                    .font(.subheadline.bold())
                Spacer()
            }

            ForEach(viewModel.courseCompletionStats, id: \.enrollment.orgUnit.id) { stat in
                HStack(spacing: 10) {
                    Text(stat.enrollment.orgUnit.name)
                        .font(.caption.weight(.medium))
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    let progress = stat.total > 0 ? Double(stat.graded) / Double(stat.total) : 0

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color(.tertiarySystemGroupedBackground))
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.indigo.opacity(0.7))
                                .frame(width: geo.size.width * min(progress, 1.0))
                        }
                    }
                    .frame(width: 60, height: 6)

                    Text("\(stat.graded)/\(stat.total)")
                        .font(.system(size: 10, weight: .semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(width: 36, alignment: .trailing)
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    // MARK: - Study Insights

    @ViewBuilder
    private var studyInsightsCard: some View {
        let totalAssignments = viewModel.totalAssignments
        let totalGraded = viewModel.totalGradedItems
        let courseCount = viewModel.activeCourses.count
        let upcomingCount = viewModel.totalUpcomingCount
        let overdueCount = viewModel.totalOverdueCount

        if courseCount > 0 {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) {
                    Image(systemName: "lightbulb.fill")
                        .font(.caption)
                        .foregroundStyle(.yellow)
                    Text("Study Insights")
                        .font(.subheadline.bold())
                    Spacer()
                }

                VStack(spacing: 8) {
                    if overdueCount == 0 && upcomingCount == 0 {
                        HStack(spacing: 10) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.body)
                                .foregroundStyle(.green)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("All caught up!")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.green)
                                Text("No pending deadlines. Great job staying on track.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    } else if overdueCount > 0 {
                        HStack(spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.body)
                                .foregroundStyle(.red)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(overdueCount) overdue assignment\(overdueCount == 1 ? "" : "s")")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.red)
                                Text("Submit these as soon as possible to avoid grade penalties.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    } else if viewModel.dueTodayCount > 0 {
                        HStack(spacing: 10) {
                            Image(systemName: "flame.fill")
                                .font(.body)
                                .foregroundStyle(.orange)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(viewModel.dueTodayCount) due today")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.orange)
                                Text("Focus on today's deadlines first.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    if let highest = viewModel.highestGradeCourse, let lowest = viewModel.lowestGradeCourse, highest.name != lowest.name {
                        Divider()
                        HStack(spacing: 10) {
                            Image(systemName: "chart.line.uptrend.xyaxis")
                                .font(.body)
                                .foregroundStyle(.blue)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Best: \(highest.name) (\(Int(highest.grade))%)")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.green)
                                    .lineLimit(1)
                                Text("Focus area: \(lowest.name) (\(Int(lowest.grade))%)")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.orange)
                                    .lineLimit(1)
                            }
                        }
                    }

                    if totalAssignments > 0 {
                        Divider()
                        HStack(spacing: 16) {
                            VStack(spacing: 2) {
                                Text("\(totalAssignments)")
                                    .font(.subheadline.bold().monospacedDigit())
                                Text("Total")
                                    .font(.system(size: 9))
                                    .foregroundStyle(.tertiary)
                            }
                            .frame(maxWidth: .infinity)

                            VStack(spacing: 2) {
                                Text("\(totalGraded)")
                                    .font(.subheadline.bold().monospacedDigit())
                                    .foregroundStyle(.green)
                                Text("Graded")
                                    .font(.system(size: 9))
                                    .foregroundStyle(.tertiary)
                            }
                            .frame(maxWidth: .infinity)

                            VStack(spacing: 2) {
                                Text("\(upcomingCount)")
                                    .font(.subheadline.bold().monospacedDigit())
                                    .foregroundStyle(.orange)
                                Text("Upcoming")
                                    .font(.system(size: 9))
                                    .foregroundStyle(.tertiary)
                            }
                            .frame(maxWidth: .infinity)

                            VStack(spacing: 2) {
                                Text("\(overdueCount)")
                                    .font(.subheadline.bold().monospacedDigit())
                                    .foregroundStyle(overdueCount > 0 ? .red : .green)
                                Text("Overdue")
                                    .font(.system(size: 9))
                                    .foregroundStyle(.tertiary)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(.secondarySystemGroupedBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [.yellow.opacity(0.2), .orange.opacity(0.1)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
            )
        }
    }

    // MARK: - Upcoming Quizzes Card

    private func upcomingQuizzesCard(_ quizzes: [(enrollment: BSMyEnrollment, quiz: BSQuiz)]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "questionmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.pink)
                Text("Upcoming Quizzes")
                    .font(.subheadline.bold())
                Spacer()
                Text("\(quizzes.count)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.pink)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.pink.opacity(0.1))
                    .clipShape(Capsule())
            }

            ForEach(quizzes.prefix(4), id: \.quiz.id) { item in
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.pink.opacity(0.6))
                        .frame(width: 3, height: 40)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.quiz.name ?? "Quiz")
                            .font(.caption.weight(.medium))
                            .lineLimit(1)
                        HStack(spacing: 6) {
                            Text(item.enrollment.orgUnit.name)
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                            if let due = item.quiz.formattedDueDate {
                                Text("\u{00B7} \(due)")
                                    .font(.system(size: 10))
                                    .foregroundStyle(.pink)
                            }
                        }
                    }

                    Spacer()

                    if let time = item.quiz.timeLimitLabel {
                        HStack(spacing: 3) {
                            Image(systemName: "timer")
                                .font(.system(size: 8))
                            Text(time)
                                .font(.system(size: 9, weight: .semibold))
                        }
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Color(.tertiarySystemGroupedBackground))
                        .clipShape(Capsule())
                    }

                    if let due = item.quiz.dueAsDate {
                        let hours = Int(due.timeIntervalSince(Date()) / 3600)
                        if hours <= 24 {
                            Text(hours < 1 ? "<1h" : "\(hours)h")
                                .font(.system(size: 9, weight: .heavy).monospacedDigit())
                                .foregroundStyle(.pink)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.pink.opacity(0.08))
                                .clipShape(Capsule())
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color.pink.opacity(0.15), lineWidth: 1)
                )
        )
    }

    // MARK: - Grade Goals Card

    @ViewBuilder
    private var gradeGoalsCard: some View {
        let needsAttention = viewModel.coursesNeedingAttention
        let onTrack = viewModel.coursesOnTrack

        if !needsAttention.isEmpty || !onTrack.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: "target")
                        .font(.caption)
                        .foregroundStyle(.orange)
                    Text("Grade Goals")
                        .font(.subheadline.bold())
                    Spacer()
                    if !onTrack.isEmpty {
                        HStack(spacing: 3) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 9))
                            Text("\(onTrack.count) on track")
                                .font(.system(size: 10, weight: .semibold))
                        }
                        .foregroundStyle(.green)
                    }
                }

                ForEach(needsAttention, id: \.enrollment.orgUnit.id) { item in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.enrollment.orgUnit.name)
                                .font(.caption.weight(.medium))
                                .lineLimit(1)
                            HStack(spacing: 4) {
                                Text("\(Int(item.current))%")
                                    .font(.caption.weight(.bold).monospacedDigit())
                                    .foregroundStyle(.orange)
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 7, weight: .bold))
                                    .foregroundStyle(.tertiary)
                                Text("\(Int(item.goal))%")
                                    .font(.caption.weight(.bold).monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Spacer()

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Color(.tertiarySystemGroupedBackground))
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Color.orange.opacity(0.7))
                                    .frame(width: geo.size.width * min(item.current / item.goal, 1.0))
                            }
                        }
                        .frame(width: 60, height: 6)

                        Text("-\(Int(item.goal - item.current))%")
                            .font(.system(size: 10, weight: .bold).monospacedDigit())
                            .foregroundStyle(.orange)
                            .frame(width: 36, alignment: .trailing)
                    }
                }

                ForEach(onTrack.prefix(2), id: \.enrollment.orgUnit.id) { item in
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(.green)
                        Text(item.enrollment.orgUnit.name)
                            .font(.caption.weight(.medium))
                            .lineLimit(1)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(Int(item.current))%")
                            .font(.system(size: 10, weight: .bold).monospacedDigit())
                            .foregroundStyle(.green)
                    }
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(.secondarySystemGroupedBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(Color.orange.opacity(0.15), lineWidth: 1)
                    )
            )
        }
    }

    // MARK: - Discussion Highlight

    @ViewBuilder
    private var discussionHighlightCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .font(.caption)
                    .foregroundStyle(.cyan)
                Text("Discussions")
                    .font(.subheadline.bold())
                Spacer()
                Text("\(viewModel.totalDiscussionForums) forums")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            let forumsWithTopics = viewModel.activeCourses.compactMap { enrollment -> (name: String, count: Int)? in
                let forums = viewModel.forumsForCourse(enrollment.orgUnit.id)
                let topicCount = forums.reduce(0) { $0 + ($1.topics?.count ?? 0) }
                guard topicCount > 0 else { return nil }
                return (name: enrollment.orgUnit.name, count: topicCount)
            }

            ForEach(forumsWithTopics.prefix(3), id: \.name) { item in
                HStack(spacing: 10) {
                    Image(systemName: "text.bubble")
                        .font(.system(size: 11))
                        .foregroundStyle(.cyan.opacity(0.7))
                        .frame(width: 20)
                    Text(item.name)
                        .font(.caption.weight(.medium))
                        .lineLimit(1)
                    Spacer()
                    Text("\(item.count) topics")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private func isRecentNews(_ news: BSNewsItem) -> Bool {
        let oneDayAgo = Date().addingTimeInterval(-86400)
        let date = viewModel.parseISO8601(news.createdDate)
        return (date ?? .distantPast) > oneDayAgo
    }

    private func dashboardUrgency(_ folder: BSDropboxFolder) -> BSAssignmentUrgency {
        guard let due = folder.dueAsDate else { return .normal }
        let hours = Calendar.current.dateComponents([.hour], from: Date(), to: due).hour ?? 0
        if due < Date() { return .overdue }
        if hours <= 24 { return .urgent }
        if hours <= 72 { return .soon }
        return .normal
    }

    private func urgencyColor(_ urgency: BSAssignmentUrgency) -> Color {
        switch urgency {
        case .overdue: return .red
        case .urgent: return .orange
        case .soon: return .yellow
        case .normal: return .blue.opacity(0.4)
        }
    }

    // MARK: - Courses

    @ViewBuilder
    private var coursesSection: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                TextField("Search courses...", text: $viewModel.courseSearchText)
                    .font(.subheadline)
                if !viewModel.courseSearchText.isEmpty {
                    Button {
                        viewModel.courseSearchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(10)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 12))

            let courses = viewModel.filteredCourses
            let sortedCourses = courses.sorted { lhs, rhs in
                let lhsPinned = viewModel.isPinned(lhs.orgUnit.id)
                let rhsPinned = viewModel.isPinned(rhs.orgUnit.id)
                if lhsPinned != rhsPinned { return lhsPinned }
                return false
            }
            if sortedCourses.isEmpty {
                BSEmptyState(icon: "book", title: viewModel.courseSearchText.isEmpty ? "No Courses" : "No Results", subtitle: viewModel.courseSearchText.isEmpty ? "No active courses found in your Brightspace account." : "No courses match \"\(viewModel.courseSearchText)\"")
            } else {
                HStack {
                    Text("\(sortedCourses.count) Active Course\(sortedCourses.count == 1 ? "" : "s")")
                        .font(.subheadline.bold())
                    Spacer()
                    if !viewModel.pinnedCourseIds.isEmpty {
                        HStack(spacing: 3) {
                            Image(systemName: "pin.fill")
                                .font(.system(size: 8))
                            Text("\(viewModel.pinnedCourseIds.count) pinned")
                                .font(.system(size: 10, weight: .semibold))
                        }
                        .foregroundStyle(.orange)
                    }
                }

                ForEach(sortedCourses, id: \.orgUnit.id) { enrollment in
                    NavigationLink(value: enrollment.orgUnit.id) {
                        BSCourseCardView(enrollment: enrollment, viewModel: viewModel, isPinned: viewModel.isPinned(enrollment.orgUnit.id))
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button {
                            viewModel.togglePinned(enrollment.orgUnit.id)
                        } label: {
                            Label(viewModel.isPinned(enrollment.orgUnit.id) ? "Unpin" : "Pin to Top", systemImage: viewModel.isPinned(enrollment.orgUnit.id) ? "pin.slash" : "pin.fill")
                        }
                        if let baseURL = BrightspaceService.shared.institutionBaseURL,
                           let url = URL(string: "\(baseURL)/d2l/home/\(enrollment.orgUnit.id)") {
                            Link(destination: url) {
                                Label("Open in Browser", systemImage: "safari")
                            }
                        }
                    }
                }
            }
        }
        .navigationDestination(for: Int.self) { orgId in
            if let enrollment = viewModel.activeCourses.first(where: { $0.orgUnit.id == orgId }) {
                BSCourseDetailView(enrollment: enrollment, viewModel: viewModel)
            }
        }
    }

    // MARK: - Upcoming

    @ViewBuilder
    private var upcomingSection: some View {
        let upcoming = viewModel.upcomingAssignments()
        let overdue = viewModel.overdueAssignments()

        if upcoming.isEmpty && overdue.isEmpty {
            BSEmptyState(icon: "checkmark.seal.fill", title: "All Caught Up!", subtitle: "No upcoming or overdue assignments. Enjoy your free time!")
        } else {
            VStack(spacing: 14) {
                upcomingFilterBar

                let filtered = viewModel.filteredUpcomingAssignments()
                if filtered.isEmpty {
                    BSEmptyState(icon: "tray", title: "No Matches", subtitle: "No assignments match this filter.")
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 6) {
                            Image(systemName: viewModel.upcomingFilter == .overdue ? "exclamationmark.triangle.fill" : "clock.fill")
                                .font(.caption)
                                .foregroundStyle(viewModel.upcomingFilter == .overdue ? .red : .orange)
                            Text("\(filtered.count) Assignment\(filtered.count == 1 ? "" : "s")")
                                .font(.subheadline.bold())
                        }

                        ForEach(filtered.prefix(25), id: \.folder.id) { item in
                            let urgency = assignmentUrgency(item.folder)
                            BSAssignmentCard(
                                folder: item.folder,
                                courseName: item.enrollment.orgUnit.name,
                                urgency: viewModel.upcomingFilter == .overdue ? .overdue : urgency,
                                orgUnitId: item.enrollment.orgUnit.id,
                                viewModel: viewModel
                            ) {
                                submissionTarget = (orgUnitId: item.enrollment.orgUnit.id, folder: item.folder, courseName: item.enrollment.orgUnit.name)
                                showBSSubmissionSheet = true
                            }
                        }
                    }
                }
            }
        }
    }

    private var upcomingFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(BrightspaceViewModel.UpcomingFilter.allCases, id: \.self) { filter in
                    let isSelected = viewModel.upcomingFilter == filter
                    let count = filterCount(for: filter)
                    Button {
                        withAnimation(.snappy(duration: 0.2)) { viewModel.upcomingFilter = filter }
                    } label: {
                        HStack(spacing: 4) {
                            Text(filter.rawValue)
                                .font(.system(size: 12, weight: .semibold))
                            if count > 0 && filter != .all {
                                Text("\(count)")
                                    .font(.system(size: 9, weight: .heavy))
                                    .foregroundStyle(isSelected ? .orange : .white)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .background(isSelected ? .white.opacity(0.9) : (filter == .overdue ? Color.red : Color.orange))
                                    .clipShape(Capsule())
                            }
                        }
                        .foregroundStyle(isSelected ? .white : .secondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(isSelected ? Color.orange : Color(.tertiarySystemGroupedBackground))
                        .clipShape(Capsule())
                    }
                }
            }
        }
        .contentMargins(.horizontal, 0)
        .sensoryFeedback(.selection, trigger: viewModel.upcomingFilter)
    }

    private func filterCount(for filter: BrightspaceViewModel.UpcomingFilter) -> Int {
        let cal = Calendar.current
        let now = Date()
        switch filter {
        case .all: return viewModel.upcomingAssignments().count
        case .dueToday: return viewModel.dueTodayCount
        case .dueSoon:
            return viewModel.upcomingAssignments().filter {
                guard let due = $0.folder.dueAsDate else { return false }
                let hours = cal.dateComponents([.hour], from: now, to: due).hour ?? 0
                return hours <= 48
            }.count
        case .thisWeek: return viewModel.thisWeekAssignmentCount
        case .overdue: return viewModel.totalOverdueCount
        }
    }

    // MARK: - Grades

    @ViewBuilder
    private var gradesSection: some View {
        let coursesWithGrades = viewModel.activeCourses.filter { !viewModel.gradesForCourse($0.orgUnit.id).isEmpty }

        if coursesWithGrades.isEmpty {
            BSEmptyState(icon: "chart.bar", title: "No Grades Yet", subtitle: "Grades will appear here once they're posted.")
        } else {
            VStack(spacing: 12) {
                if let gpa = viewModel.overallGPA {
                    HStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .stroke(Color(.tertiarySystemGroupedBackground), lineWidth: 8)
                            Circle()
                                .trim(from: 0, to: gpa / 100)
                                .stroke(gpa >= 80 ? Color.green : gpa >= 60 ? Color.orange : Color.red, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            VStack(spacing: 0) {
                                Text("\(Int(gpa))%")
                                    .font(.title3.bold().monospacedDigit())
                                Text("overall")
                                    .font(.system(size: 9))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(width: 80, height: 80)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Overall Average")
                                .font(.headline)
                            Text("\(coursesWithGrades.count) courses with grades")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("\(viewModel.totalGradedItems) graded items")
                                .font(.caption)
                                .foregroundStyle(.tertiary)

                            HStack(spacing: 12) {
                                if let high = viewModel.highestGradeCourse {
                                    HStack(spacing: 3) {
                                        Image(systemName: "arrow.up.circle.fill")
                                            .font(.system(size: 10))
                                        Text("\(Int(high.grade))%")
                                            .font(.caption.weight(.bold).monospacedDigit())
                                    }
                                    .foregroundStyle(.green)
                                }
                                if let low = viewModel.lowestGradeCourse {
                                    HStack(spacing: 3) {
                                        Image(systemName: "arrow.down.circle.fill")
                                            .font(.system(size: 10))
                                        Text("\(Int(low.grade))%")
                                            .font(.caption.weight(.bold).monospacedDigit())
                                    }
                                    .foregroundStyle(.red)
                                }
                            }
                        }
                        Spacer()
                    }
                    .padding(16)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 16))
                }

                ForEach(coursesWithGrades, id: \.orgUnit.id) { enrollment in
                    BSCourseGradeCard(enrollment: enrollment, viewModel: viewModel)
                }
            }
        }
    }

    // MARK: - Calendar

    @ViewBuilder
    private var calendarSection: some View {
        let events = viewModel.upcomingCalendarEvents
        let todayEvents = viewModel.todayEvents

        if events.isEmpty && todayEvents.isEmpty {
            BSEmptyState(icon: "calendar", title: "No Events", subtitle: "Calendar events will appear here when available.")
        } else {
            VStack(spacing: 14) {
                if !todayEvents.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 6) {
                            Image(systemName: "sun.max.fill")
                                .font(.caption)
                                .foregroundStyle(.orange)
                            Text("Today")
                                .font(.subheadline.bold())
                            Spacer()
                            Text("\(todayEvents.count) event\(todayEvents.count == 1 ? "" : "s")")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        ForEach(todayEvents, id: \.event.id) { item in
                            BSCalendarEventCard(event: item.event, courseName: item.enrollment.orgUnit.name, accentColor: .orange)
                        }
                    }
                }

                let futureEvents = events.filter { !Calendar.current.isDateInToday($0.event.startAsDate ?? .distantPast) }

                if !futureEvents.isEmpty {
                    let grouped = groupEventsByDate(futureEvents)

                    ForEach(grouped, id: \.date) { group in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 6) {
                                Image(systemName: "calendar")
                                    .font(.caption)
                                    .foregroundStyle(.purple)
                                Text(group.label)
                                    .font(.subheadline.bold())
                                Spacer()
                            }

                            ForEach(group.events, id: \.event.id) { item in
                                BSCalendarEventCard(event: item.event, courseName: item.enrollment.orgUnit.name, accentColor: .purple)
                            }
                        }
                    }
                }
            }
        }
    }

    private struct DateGroup {
        let date: Date
        let label: String
        let events: [(enrollment: BSMyEnrollment, event: BSCalendarEvent)]
    }

    private func groupEventsByDate(_ events: [(enrollment: BSMyEnrollment, event: BSCalendarEvent)]) -> [DateGroup] {
        let cal = Calendar.current
        var dict: [Date: [(enrollment: BSMyEnrollment, event: BSCalendarEvent)]] = [:]

        for item in events {
            guard let date = item.event.startAsDate else { continue }
            let day = cal.startOfDay(for: date)
            dict[day, default: []].append(item)
        }

        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"

        return dict.keys.sorted().prefix(14).map { day in
            let label: String
            if cal.isDateInTomorrow(day) {
                label = "Tomorrow"
            } else {
                label = formatter.string(from: day)
            }
            return DateGroup(date: day, label: label, events: dict[day] ?? [])
        }
    }

    // MARK: - News

    @ViewBuilder
    private var newsSection: some View {
        let allNews = viewModel.sortedNewsItems

        if allNews.isEmpty {
            BSEmptyState(icon: "megaphone", title: "No Announcements", subtitle: "Course news will appear here.")
        } else {
            VStack(spacing: 10) {
                ForEach(allNews.prefix(30), id: \.news.id) { item in
                    BSNewsCard(news: item.news, courseName: item.enrollment.orgUnit.name, isRecent: isRecentNews(item.news))
                }
            }
        }
    }

    private func assignmentUrgency(_ folder: BSDropboxFolder) -> BSAssignmentUrgency {
        guard let due = folder.dueAsDate else { return .normal }
        let hours = Calendar.current.dateComponents([.hour], from: Date(), to: due).hour ?? 0
        if due < Date() { return .overdue }
        if hours <= 24 { return .urgent }
        if hours <= 72 { return .soon }
        return .normal
    }
}

// MARK: - Subviews

private struct BSCourseCardView: View {
    let enrollment: BSMyEnrollment
    let viewModel: BrightspaceViewModel
    var isPinned: Bool = false

    private let courseColors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]

    private var courseColor: Color {
        let hash = abs(enrollment.orgUnit.id.hashValue)
        return courseColors[hash % courseColors.count]
    }

    private var gradeAvg: Double? {
        viewModel.courseGradeAverage(for: enrollment.orgUnit.id)
    }

    private var upcomingCount: Int {
        viewModel.upcomingAssignmentsForCourse(enrollment.orgUnit.id).count
    }

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .bottomLeading) {
                LinearGradient(
                    colors: [courseColor.opacity(0.8), courseColor.opacity(0.4)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .frame(height: 56)
                .overlay(alignment: .topTrailing) {
                    HStack(spacing: 6) {
                        if isPinned {
                            Image(systemName: "pin.fill")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(6)
                                .background(.ultraThinMaterial)
                                .clipShape(Circle())
                        }
                        if let avg = gradeAvg {
                            Text("\(Int(avg))%")
                                .font(.system(size: 13, weight: .heavy).monospacedDigit())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(.ultraThinMaterial)
                                .clipShape(Capsule())
                        }
                    }
                    .padding(8)
                }

                HStack(spacing: 6) {
                    if let code = enrollment.orgUnit.code, !code.isEmpty {
                        Text(code)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.9))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(.white.opacity(0.2))
                            .clipShape(Capsule())
                    }
                    if upcomingCount > 0 {
                        HStack(spacing: 3) {
                            Image(systemName: "clock.fill")
                                .font(.system(size: 8))
                            Text("\(upcomingCount) due")
                                .font(.system(size: 10, weight: .semibold))
                        }
                        .foregroundStyle(.white.opacity(0.9))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(.white.opacity(0.2))
                        .clipShape(Capsule())
                    }
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 8)
            }
            .clipShape(.rect(topLeadingRadius: 16, topTrailingRadius: 16))

            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(courseColor.gradient)
                    .frame(width: 42, height: 42)
                    .overlay {
                        Text(String(enrollment.orgUnit.name.prefix(2)).uppercased())
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    .shadow(color: courseColor.opacity(0.3), radius: 4, y: 2)

                VStack(alignment: .leading, spacing: 3) {
                    Text(enrollment.orgUnit.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)

                    if let role = enrollment.access?.classlListRoleName, !role.isEmpty {
                        Text(role)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(12)

            Divider().padding(.horizontal, 12)

            HStack(spacing: 0) {
                BSCourseMiniStat(
                    value: "\(viewModel.assignmentsForCourse(enrollment.orgUnit.id).count)",
                    label: "Assignments",
                    color: .blue
                )
                BSCourseMiniStat(
                    value: "\(viewModel.gradesForCourse(enrollment.orgUnit.id).filter { $0.pointsNumerator != nil }.count)",
                    label: "Graded",
                    color: .green
                )
                BSCourseMiniStat(
                    value: "\(viewModel.contentForCourse(enrollment.orgUnit.id).count)",
                    label: "Modules",
                    color: .purple
                )
                BSCourseMiniStat(
                    value: "\(viewModel.newsForCourse(enrollment.orgUnit.id).count)",
                    label: "News",
                    color: .teal
                )
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 10)
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }
}

private struct BSCourseMiniStat: View {
    let value: String
    let label: String
    var color: Color = .primary

    var body: some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(value == "0" ? .tertiary : .primary)
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct BSCourseGradeBar: Identifiable {
    let name: String
    let percentage: Double
    let orgId: Int
    var id: Int { orgId }

    var shortName: String {
        let parts = name.split(separator: " ")
        if parts.count > 3 {
            return parts.prefix(3).joined(separator: " ") + "…"
        }
        return name.count > 25 ? String(name.prefix(22)) + "…" : name
    }
}

nonisolated enum BSAssignmentUrgency: Sendable {
    case overdue, urgent, soon, normal
}

private struct BSAssignmentCard: View {
    let folder: BSDropboxFolder
    let courseName: String
    let urgency: BSAssignmentUrgency
    var orgUnitId: Int = 0
    var viewModel: BrightspaceViewModel?
    var onSubmitTapped: (() -> Void)?

    private var urgencyColor: Color {
        switch urgency {
        case .overdue: return .red
        case .urgent: return .orange
        case .soon: return .yellow
        case .normal: return .blue.opacity(0.4)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(urgencyColor)
                    .frame(width: 4)

                VStack(alignment: .leading, spacing: 6) {
                    Text(folder.name)
                        .font(.subheadline.weight(.medium))
                        .lineLimit(2)

                    HStack(spacing: 8) {
                        Label(courseName, systemImage: "book.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    if let due = folder.formattedDueDate {
                        Label(due, systemImage: "calendar")
                            .font(.caption)
                            .foregroundStyle(urgency == .overdue ? .red : urgency == .urgent ? .orange : .secondary)
                    }

                    if let instructions = folder.instructions?.text, !instructions.isEmpty {
                        Text(instructions)
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                            .lineLimit(2)
                    }
                }

                Spacer()

                VStack(spacing: 4) {
                    if urgency == .overdue {
                        Text("OVERDUE")
                            .font(.system(size: 9, weight: .heavy))
                            .foregroundStyle(.red)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.red.opacity(0.08))
                            .clipShape(Capsule())
                    } else if urgency == .urgent {
                        Text("DUE SOON")
                            .font(.system(size: 9, weight: .heavy))
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.orange.opacity(0.08))
                            .clipShape(Capsule())
                    }

                    if let due = folder.dueAsDate, urgency != .overdue {
                        let remaining = due.timeIntervalSince(Date())
                        let hours = Int(remaining / 3600)
                        if hours > 0 && hours <= 72 {
                            Text(hours < 24 ? "\(hours)h" : "\(hours / 24)d \(hours % 24)h")
                                .font(.system(size: 9, weight: .semibold).monospacedDigit())
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
            }
            .padding(14)

            Divider().padding(.horizontal, 14)

            HStack(spacing: 0) {
                if onSubmitTapped != nil {
                    Button {
                        onSubmitTapped?()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.up.doc.fill")
                                .font(.caption.weight(.semibold))
                            Text("Submit")
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(.orange)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                    }

                    Divider().frame(height: 20)
                }

                if orgUnitId > 0,
                   let baseURL = BrightspaceService.shared.institutionBaseURL,
                   let url = URL(string: "\(baseURL)/d2l/lms/dropbox/user/folder_submit_files.d2l?db=\(folder.id)&grpid=0&isprv=0&bp=0&ou=\(orgUnitId)") {
                    Link(destination: url) {
                        HStack(spacing: 6) {
                            Image(systemName: "safari")
                                .font(.caption.weight(.semibold))
                            Text("View in Brightspace")
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                    }
                }
            }
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
    }
}

private struct BSCourseGradeCard: View {
    let enrollment: BSMyEnrollment
    let viewModel: BrightspaceViewModel

    private let courseColors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]

    private var courseColor: Color {
        let hash = abs(enrollment.orgUnit.id.hashValue)
        return courseColors[hash % courseColors.count]
    }

    private var grades: [BSGradeValue] {
        viewModel.gradesForCourse(enrollment.orgUnit.id)
    }

    private var avg: Double? {
        viewModel.courseGradeAverage(for: enrollment.orgUnit.id)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(courseColor.gradient)
                    .frame(width: 36, height: 36)
                    .overlay {
                        Text(String(enrollment.orgUnit.name.prefix(2)).uppercased())
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                    }

                VStack(alignment: .leading, spacing: 2) {
                    Text(enrollment.orgUnit.name)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    if let code = enrollment.orgUnit.code, !code.isEmpty {
                        Text(code)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                if let avg {
                    VStack(spacing: 1) {
                        Text("\(Int(avg))%")
                            .font(.title3.bold())
                            .foregroundStyle(avg >= 80 ? .green : avg >= 60 ? .orange : .red)
                        Text("avg")
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                    }
                }
            }

            ForEach(grades.filter { $0.pointsNumerator != nil }) { grade in
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(grade.gradeObjectName ?? "Grade Item")
                            .font(.caption.weight(.medium))
                            .lineLimit(1)
                        if let displayed = grade.displayedGrade, !displayed.isEmpty {
                            Text(displayed)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()

                    if let num = grade.pointsNumerator, let den = grade.pointsDenominator {
                        HStack(spacing: 4) {
                            Text("\(Int(num))/\(Int(den))")
                                .font(.caption.weight(.semibold))
                                .monospacedDigit()
                            if let pct = grade.percentage {
                                Text("\(Int(pct))%")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(pct >= 80 ? .green : pct >= 60 ? .orange : .red)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background((pct >= 80 ? Color.green : pct >= 60 ? Color.orange : Color.red).opacity(0.1))
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }
                .padding(.vertical, 4)

                if grade.id != grades.filter({ $0.pointsNumerator != nil }).last?.id {
                    Divider()
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }
}

private struct BSCalendarEventCard: View {
    let event: BSCalendarEvent
    let courseName: String
    let accentColor: Color

    var body: some View {
        HStack(spacing: 12) {
            VStack(spacing: 2) {
                if let date = event.startAsDate {
                    Text(date.formatted(.dateTime.day()))
                        .font(.title3.bold().monospacedDigit())
                    Text(date.formatted(.dateTime.weekday(.abbreviated)).uppercased())
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(accentColor)
                } else {
                    Image(systemName: "calendar")
                        .font(.title3)
                        .foregroundStyle(accentColor)
                }
            }
            .frame(width: 44, height: 44)
            .background(accentColor.opacity(0.1))
            .clipShape(.rect(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 4) {
                Text(event.title ?? "Event")
                    .font(.subheadline.weight(.medium))
                    .lineLimit(2)

                HStack(spacing: 6) {
                    Text(courseName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)

                    if let time = event.formattedStart {
                        Text("\u{00B7}")
                            .foregroundStyle(.tertiary)
                        Text(time)
                            .font(.caption)
                            .foregroundStyle(accentColor)
                    }
                }
            }

            Spacer()

            if let start = event.startAsDate, let end = event.endAsDate {
                let duration = end.timeIntervalSince(start)
                let mins = Int(duration / 60)
                if mins > 0 {
                    Text(mins >= 60 ? "\(mins / 60)h\(mins % 60 > 0 ? " \(mins % 60)m" : "")" : "\(mins)m")
                        .font(.system(size: 10, weight: .semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Color(.tertiarySystemGroupedBackground))
                        .clipShape(Capsule())
                }
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

private struct BSNewsCard: View {
    let news: BSNewsItem
    let courseName: String
    var isRecent: Bool = false
    @State private var isExpanded: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: "megaphone.fill")
                        .font(.system(size: 10))
                    Text(courseName)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                }
                .foregroundStyle(.orange)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.orange.opacity(0.1))
                .clipShape(Capsule())

                Spacer()

                if isRecent {
                    HStack(spacing: 3) {
                        Circle()
                            .fill(.teal)
                            .frame(width: 5, height: 5)
                        Text("NEW")
                            .font(.system(size: 8, weight: .heavy))
                            .foregroundStyle(.teal)
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Color.teal.opacity(0.1))
                    .clipShape(Capsule())
                }

                if let date = news.formattedDate {
                    Text(date)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }

            if let title = news.title, !title.isEmpty {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(isExpanded ? nil : 2)
            }

            if let body = news.body?.text, !body.isEmpty {
                Text(body)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(isExpanded ? nil : 3)

                if body.count > 150 {
                    Button {
                        withAnimation(.snappy(duration: 0.25)) { isExpanded.toggle() }
                    } label: {
                        HStack(spacing: 4) {
                            Text(isExpanded ? "Show Less" : "Read More")
                            Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                .font(.system(size: 8, weight: .bold))
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.orange)
                    }
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

private struct BSEmptyState: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.08))
                    .frame(width: 80, height: 80)
                Image(systemName: icon)
                    .font(.system(size: 30))
                    .foregroundStyle(.orange.opacity(0.6))
                    .symbolEffect(.pulse, options: .repeating.speed(0.3))
            }
            Text(title)
                .font(.headline)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
        .padding(.bottom, 20)
    }
}

struct BrightspaceSetupSheet: View {
    @Bindable var viewModel: BrightspaceViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(Color.orange.opacity(0.12))
                                .frame(width: 64, height: 64)
                            Image(systemName: "building.columns.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(.orange)
                        }

                        Text("Brightspace Settings")
                            .font(.headline)

                        Text("Manage your Brightspace connection.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                .listRowBackground(Color.clear)

                Section {
                    TextField("mycollege.brightspace.com", text: $viewModel.institutionURL)
                        .textContentType(.URL)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                } header: {
                    Text("Institution URL")
                } footer: {
                    Text("The URL you use to access Brightspace (e.g. mycollege.brightspace.com)")
                }

                if viewModel.isSignedIn {
                    Section {
                        if let profile = viewModel.userProfile {
                            HStack(spacing: 12) {
                                Image(systemName: "person.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(.orange)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(profile.displayName)
                                        .font(.subheadline.weight(.medium))
                                    if let unique = profile.uniqueName {
                                        Text(unique)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }

                        Button(role: .destructive) {
                            viewModel.signOut()
                            dismiss()
                        } label: {
                            Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                        }
                    } header: {
                        Text("Account")
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        viewModel.saveInstitutionURL()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

struct BrightspaceAdvancedSetupSheet: View {
    @Bindable var viewModel: BrightspaceViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(Color.orange.opacity(0.12))
                                .frame(width: 56, height: 56)
                            Image(systemName: "lock.shield.fill")
                                .font(.system(size: 24))
                                .foregroundStyle(.orange)
                        }

                        Text("OAuth2 Setup")
                            .font(.headline)

                        Text("Use this if your institution provides OAuth2 credentials for API access.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                .listRowBackground(Color.clear)

                Section {
                    TextField("mycollege.brightspace.com", text: $viewModel.institutionURL)
                        .textContentType(.URL)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                } header: {
                    Text("Institution URL")
                }

                Section {
                    TextField("Client ID", text: $viewModel.clientId)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                } header: {
                    Text("OAuth2 Client ID")
                } footer: {
                    Text("Ask your college's IT department for the OAuth2 Client ID. Redirect URI: studystreak://brightspace/callback")
                }

                Section {
                    Button {
                        viewModel.saveConfiguration()
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            viewModel.signInWithOAuth()
                        }
                    } label: {
                        HStack {
                            Spacer()
                            Label("Save & Sign In with OAuth2", systemImage: "arrow.right.circle.fill")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                        }
                    }
                    .disabled(
                        viewModel.institutionURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                        viewModel.clientId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    )
                }

                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("How to get OAuth2 credentials", systemImage: "questionmark.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.orange)

                        VStack(alignment: .leading, spacing: 6) {
                            advancedStep(number: 1, text: "Contact your college's IT/LMS admin")
                            advancedStep(number: 2, text: "Request an OAuth2 app registration")
                            advancedStep(number: 3, text: "Provide redirect URI: studystreak://brightspace/callback")
                            advancedStep(number: 4, text: "Enter the Client ID above")
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Advanced Setup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func advancedStep(number: Int, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.caption2.bold())
                .foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(Color.orange)
                .clipShape(Circle())

            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
